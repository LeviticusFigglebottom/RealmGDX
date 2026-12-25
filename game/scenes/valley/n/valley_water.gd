class_name ValleyWater
extends Node3D
## Lane N water (docs/cloud/n/reach/water.md): rowboats and swimming in the Living Valley.
##   - Wade's Boats: Osric Wade the boatwright's post at the landward end of the millpond's fishing jetty
##     (data/ai/water_craft.json). Its card hires a skiff (fee, deposit back when it is tied up at the jetty again)
##     or sells one. The boats are RowboatSim's (LivelihoodsSession.rowboats): they float, are rowed and save with
##     the journey (valley_state), and stay where they were left.
##   - In a boat: interact beside your boat boards it (the rower's seat; the body is carried, RigActor.carrier); the
##     movement actions row it (forward strokes both oars, steering pulls one oar harder, back backs water); a bank
##     stops it. Interact again steps ashore on the nearest dry bank within reach, or onto the jetty head (the boat is
##     tied up there).
##   - Swimming is SwimController's (ValleySession.swim over ValleyWorld.query_water_y: the millpond and the river).
##     The valley's rules on top: a swimmer spends stamina (stroking more than treading) and is told to make for the
##     bank when it runs out; at no breath the swimmer chokes, and who is not up in time is defeated by the water
##     (`_choke`, `rescue`): pulled out, some hours and some coin the poorer.
##     He is warned before that.
## One node under LivingValley (`of()`), built from ValleyEconomyBinding.after_world_ready, keyed by player slot; the
## local slot's interact arrives here before the scene's own (a later child gets _unhandled_input first).

signal boat_hired(slot: int, boat_id: int)
signal boat_bought(slot: int, boat_id: int)
signal boat_returned(slot: int, boat_id: int)
signal boarded(slot: int, boat_id: int)
signal landed(slot: int, boat_id: int, at: Vector3)
signal gasped(slot: int)

const NODE_NAME := "ValleyWater"
const DATA := "water_craft"
const TICK_S := 0.2
const POST_REACH_M := 2.6
## The jetty (ValleySitePlan decks): its head over the pond and the boards to the shore. The mooring lies off the
## head's west end, the step onto the head beside it, the post on the bank past the boards' landward end.
const JETTY_HEAD := Rect2(-69.5, 27.5, 5.25, 5.5)
const MOOR_AT := Vector2(-71.3, 30.25)
const MOOR_YAW := -PI * 0.5
const JETTY_STEP := Vector2(-68.9, 30.25)
const POST_WANT := Vector2(-55.0, 28.4)
const DOCK_ID := "wade_jetty"

var host: Node = null
var world: ValleyWorld = null
var visuals := true
var post_pos := Vector3.INF
var aboard: Dictionary = {}          # slot -> boat_id the slot's body is carried by
var hires: Dictionary = {}           # slot -> {"boat_id": int, "deposit_cp": int}
var last_toast := ""
var toast_log: Array[String] = []    # the last few toasts said (newest last), for the tests and the HUD's history
var last_prompt := ""
var gasps := 0
var landings := 0
var _carriers: Dictionary = {}       # boat_id -> BoatCarrier
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _accum := 0.0
var _prompt_owned := false
var _seen_load := 0
var _saved_layers: Dictionary = {}   # actor instance id -> [layer, mask]
var _warned: Dictionary = {}         # "slot:kind" -> true while the warning stands
var drowned: Dictionary = {}         # slot -> where the water beat him, until he is told what came of it
var _gasp_lock: Dictionary = {}      # slot -> true until breath is back
var _post_node: Node3D = null


## The boat a rower sits in: RigActor.carrier hands the carried body here, and the boat's mesh hangs on it.
class BoatCarrier extends Node3D:
	var water: ValleyWater = null
	var boat_id := 0
	var rider: RigActor = null

	func carry(actor: RigActor, _dt: float) -> void:
		if actor == rider and water != null:
			water.place_rider(self)

	func rider_pose(_pose: Dictionary) -> void:
		pass


static func of(p_host: Node) -> ValleyWater:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_water.gd of:80")
	if n is ValleyWater:
		return n as ValleyWater
	zzt = LoadTrace.zz(zzt, "valley_water.gd of:82")
	var nw := ValleyWater.new()
	zzt = LoadTrace.zz(zzt, "valley_water.gd of:83")
	nw.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_water.gd of:84")
	nw.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_water.gd of:85")
	p_host.add_child(nw)
	zzt = LoadTrace.zz(zzt, "valley_water.gd of:86")
	return nw


static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return AiData.load_doc(DATA)


static func section(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return data().get(key, {}) as Dictionary


static func rf(sec: String, key: String, fallback := 0.0) -> float:
	var zzt := Time.get_ticks_usec()
	return float(section(sec).get(key, fallback))


static func prompt(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(section("prompts").get(key, ""))


static func line(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((section("boatwright").get("lines", {}) as Dictionary).get(key, ""))


static func skiff() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (section("boats").get("skiff", {}) as Dictionary)


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_water.gd _session:119")
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var zzt := Time.get_ticks_usec()
	if host == null or slot != _slot():
		return null
	zzt = LoadTrace.zz(zzt, "valley_water.gd _actor:125")
	var a: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_water.gd _actor:126")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func rowboats() -> RowboatSim:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_water.gd rowboats:131")
	return sess.livelihoods.rowboats if (sess != null and sess.livelihoods != null) else null


# ------------------------------------------------------------------ building

var _stale := false                   # the ground under it is another (ValleyWorld.ground_is_another)


func _on_ground() -> void:
	var zzt := Time.get_ticks_usec()
	_stale = true
	zzt = LoadTrace.zz(zzt, "valley_water.gd _on_ground:141")
	build.call_deferred(world, visuals)


## Places the post and the boats' carriers on `p_world` (idempotent per world), wires the save capture and puts back
## what the last load restored.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null or p_world.landscape == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd build:149")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_water.gd build:150")
	var ad := ValleyWaterSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_water.gd build:151")
	if ad != null:
		ad.capture_boats = Callable(self, &"capture_slot")
	zzt = LoadTrace.zz(zzt, "valley_water.gd build:153")
	InventoryScreen.water_near_fn = water_near
	zzt = LoadTrace.zz(zzt, "valley_water.gd build:154")
	if not p_world.ground_is_another.is_connected(_on_ground):
		p_world.ground_is_another.connect(_on_ground)
	zzt = LoadTrace.zz(zzt, "valley_water.gd build:156")
	if p_world != world or _stale:
		_clear()
		_stale = false
		world = p_world
		visuals = p_visuals
		post_pos = _find_post()
		if visuals:
			_build_post_visual()
	zzt = LoadTrace.zz(zzt, "valley_water.gd build:164")
	if ad != null and ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		var r: Variant = ad.take_restored(_slot(), "hire")
		apply_restored(_slot(), r as Dictionary if r is Dictionary else {})
	zzt = LoadTrace.zz(zzt, "valley_water.gd build:168")
	_sync_boats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd build:169")
	ValleySaddle.of(host).build()            # the horse's gear and fighting from the saddle (same lane)


func _clear() -> void:
	var zzt := Time.get_ticks_usec()
	for slot: Variant in aboard.keys():
		_release_rider(int(slot))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clear:175")
	aboard.clear()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clear:176")
	for c in get_children():
		remove_child(c)
		c.free()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clear:179")
	_carriers.clear()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clear:180")
	_card = null
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clear:181")
	_post_node = null


## Cloud X (LOOK_1 no. 4): is there water within WATER_NEAR_M of this player? The pack speaks of swimming only then.
const WATER_NEAR_M := 20.0

func water_near(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd water_near:189")
	if a == null or world == null or not is_instance_valid(world):
		return false
	zzt = LoadTrace.zz(zzt, "valley_water.gd water_near:191")
	var at := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_water.gd water_near:192")
	for r: float in [0.0, WATER_NEAR_M * 0.5, WATER_NEAR_M]:
		for k in (1 if r == 0.0 else 12):
			if is_finite(world.query_water_y(at + Vector3(cos(TAU * k / 12.0), 0.0, sin(TAU * k / 12.0)) * r)):
				return true
	zzt = LoadTrace.zz(zzt, "valley_water.gd water_near:196")
	return false


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	if InventoryScreen.water_near_fn == Callable(self, &"water_near"):
		InventoryScreen.water_near_fn = Callable()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _exit_tree:202")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _exit_tree:203")
	var ad := ValleyWaterSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_water.gd _exit_tree:204")
	if ad != null:
		ad.capture_boats = Callable()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _exit_tree:206")
	for slot: Variant in aboard.keys():
		_release_rider(int(slot), false)      # the valley is going: nothing to take up again
	zzt = LoadTrace.zz(zzt, "valley_water.gd _exit_tree:208")
	aboard.clear()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _exit_tree:209")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _exit_tree:211")
	_clear_prompt()


## The post's spot: dry, walkable ground by the jetty's landward end (searched out from POST_WANT).
func _find_post() -> Vector3:
	var zzt := Time.get_ticks_usec()
	for r in [0.0, 0.75, 1.5, 2.25, 3.0]:
		for k in 8:
			var a := TAU * float(k) / 8.0
			var p := POST_WANT + Vector2(cos(a), sin(a)) * float(r)
			if _dry_walkable(p):
				return Vector3(p.x, world.ground_y_at(p.x, p.y), p.y)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _find_post:222")
	return Vector3(POST_WANT.x, world.ground_y_at(POST_WANT.x, POST_WANT.y), POST_WANT.y)


func _dry_walkable(p: Vector2) -> bool:
	var zzt := Time.get_ticks_usec()
	var gy := world.ground_y_at(p.x, p.y)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _dry_walkable:227")
	var q := Vector3(p.x, gy, p.y)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _dry_walkable:228")
	if not world.is_walkable(q):
		return false
	zzt = LoadTrace.zz(zzt, "valley_water.gd _dry_walkable:230")
	var wy := world.query_water_y(q)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _dry_walkable:231")
	return not is_finite(wy) or wy - gy < 0.45


func _build_post_visual() -> void:
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _build_post_visual:237")
	var si := StandIns.new()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _build_post_visual:238")
	si.name = "WadePost"
	zzt = LoadTrace.zz(zzt, "valley_water.gd _build_post_visual:239")
	si.host = host
	zzt = LoadTrace.zz(zzt, "valley_water.gd _build_post_visual:240")
	_post_node = si
	zzt = LoadTrace.zz(zzt, "valley_water.gd _build_post_visual:241")
	add_child(si)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _build_post_visual:242")
	var inland := StandIns.yaw_to(post_pos, Vector3(0.0, 0.0, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _build_post_visual:243")
	si.prop("boat_hire", StandIns.low_ground(world, post_pos), inland, true)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _build_post_visual:244")
	var by := post_pos + Vector3(cos(inland), 0.0, -sin(inland)) * 1.25
	zzt = LoadTrace.zz(zzt, "valley_water.gd _build_post_visual:245")
	si.person("osric_wade", {"role": &"fisher", "sex": &"m", "age_band": &"adult"}, StandIns.low_ground(world, by), inland, &"idle_look", &"pail")


func _carrier(bid: int) -> BoatCarrier:
	var zzt := Time.get_ticks_usec()
	var c: BoatCarrier = _carriers.get(bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _carrier:250")
	if c != null and is_instance_valid(c):
		return c
	zzt = LoadTrace.zz(zzt, "valley_water.gd _carrier:252")
	c = BoatCarrier.new()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _carrier:253")
	c.name = "Boat%d" % bid
	zzt = LoadTrace.zz(zzt, "valley_water.gd _carrier:254")
	c.water = self
	zzt = LoadTrace.zz(zzt, "valley_water.gd _carrier:255")
	c.boat_id = bid
	zzt = LoadTrace.zz(zzt, "valley_water.gd _carrier:256")
	add_child(c)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _carrier:257")
	if visuals:
		var built := RowboatSim.build_rowboat_volume(&"oak", true)
		var mesh: Variant = built.get("mesh")
		if mesh is Mesh:
			var mi := MeshInstance3D.new()
			# The hull through the same bake as every voxel prop, or it draws with no material: white.
			mi.mesh = RigBake.merge([{"mesh": mesh}])
			var org: Vector3i = built["origin"]
			mi.position = -Vector3(org) * RowboatSim.VOX
			c.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _carrier:267")
	_carriers[bid] = c
	zzt = LoadTrace.zz(zzt, "valley_water.gd _carrier:268")
	return c


## Carriers for the boats there are, none for the boats there are not; each set where its boat is.
func _sync_boats() -> void:
	var zzt := Time.get_ticks_usec()
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _sync_boats:274")
	if rb == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _sync_boats:276")
	var ids := rb.boat_ids()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _sync_boats:277")
	for bid_v: Variant in _carriers.keys():
		if not (int(bid_v) in ids):
			var c: BoatCarrier = _carriers[bid_v]
			if is_instance_valid(c):
				remove_child(c)
				c.free()
			_carriers.erase(bid_v)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _sync_boats:284")
	for bid: int in ids:
		var st := rb.state_of_boat(bid)
		var c := _carrier(bid)
		c.global_transform = Transform3D(Basis(Vector3.UP, float(st["yaw"])), st["pos"] as Vector3)
		var rs := int(st["rower_slot"])
		if rs >= 0 and not aboard.has(rs) and _actor(rs) != null:
			_seat(rs, bid)               # a load put the rower back in his seat


# ------------------------------------------------------------------ the boatwright

func _clock_minute() -> int:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get("ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clock_minute:297")
	if ai is AiDirector and (ai as AiDirector).clock != null:
		return (ai as AiDirector).clock.minute_of_day()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clock_minute:299")
	return 12 * 60


func boatwright_open() -> bool:
	var zzt := Time.get_ticks_usec()
	var bw := section("boatwright")
	zzt = LoadTrace.zz(zzt, "valley_water.gd boatwright_open:304")
	return AiData.in_window(_clock_minute(), AiData.parse_hm(String(bw.get("open_hm", "06:00"))), AiData.parse_hm(String(bw.get("close_hm", "20:00"))))


## The boats `slot` owns (bought or hired) that are still afloat or ashore, not sunk.
func boats_of(slot: int) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_water.gd boats_of:310")
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd boats_of:311")
	if rb == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_water.gd boats_of:313")
	for bid: int in rb.boat_ids():
		var st := rb.state_of_boat(bid)
		if int(st["owner_slot"]) == slot and not bool(st["sunk"]):
			out.append(bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd boats_of:317")
	return out


func _purse(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _purse:322")
	if sess == null or sess.surfaces == null or not sess.surfaces.has_player(slot):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_water.gd _purse:324")
	if sess.purse != null:
		sess.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _purse:326")
	return sess.surfaces.coin_of(slot)


## Moves `delta` copper into the one purse (negative pays out), then reconciles every mirror (as ValleyMounts.buy_horse).
func _credit(slot: int, delta: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _credit:332")
	sess.surfaces.credit_coin(slot, delta)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _credit:333")
	if sess.purse != null:
		sess.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _credit:335")
	var deeds: Variant = sess.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_water.gd _credit:336")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


func _new_boat(slot: int, boat_name: String) -> int:
	var zzt := Time.get_ticks_usec()
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _new_boat:342")
	var bid := 1
	zzt = LoadTrace.zz(zzt, "valley_water.gd _new_boat:343")
	for b: int in rb.boat_ids():
		bid = maxi(bid, b + 1)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _new_boat:345")
	var wy := world.query_water_y(Vector3(MOOR_AT.x, world.water_level, MOOR_AT.y))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _new_boat:346")
	var y := (wy if is_finite(wy) else world.water_level) - 0.2
	zzt = LoadTrace.zz(zzt, "valley_water.gd _new_boat:347")
	var r := rb.spawn_boat(bid, slot, Vector3(MOOR_AT.x, y, MOOR_AT.y), MOOR_YAW, boat_name, float(skiff().get("max_cargo_kg", 160.0)))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _new_boat:348")
	if not bool(r.get("ok", false)):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_water.gd _new_boat:350")
	rb.moor_boat(bid, DOCK_ID, Vector3(MOOR_AT.x, y, MOOR_AT.y))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _new_boat:351")
	_sync_boats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _new_boat:352")
	return bid


## The card's offers for `slot`: [{id, text, hint, enabled}].
func card_choices(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var card := section("card")
	zzt = LoadTrace.zz(zzt, "valley_water.gd card_choices:358")
	var sk := skiff()
	zzt = LoadTrace.zz(zzt, "valley_water.gd card_choices:359")
	var have := _purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd card_choices:360")
	var open := boatwright_open()
	zzt = LoadTrace.zz(zzt, "valley_water.gd card_choices:361")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_water.gd card_choices:362")
	var purse_hint := String(card.get("purse", "")).format({"have": have})
	zzt = LoadTrace.zz(zzt, "valley_water.gd card_choices:363")
	if hires.has(slot):
		var bid := int((hires[slot] as Dictionary)["boat_id"])
		var at_jetty := is_at_jetty(bid)
		out.append({"id": "return", "text": String(card.get("return", "")), "hint": String(card.get("return_hint", "")) if not at_jetty else purse_hint,
			"enabled": at_jetty and not aboard.has(slot)})
	else:
		var cost := int(sk.get("hire_cp", 6)) + int(sk.get("deposit_cp", 20))
		out.append({"id": "hire", "text": String(card.get("hire", "")).format({"fee": int(sk.get("hire_cp", 6)), "deposit": int(sk.get("deposit_cp", 20))}),
			"hint": line("shut") if not open else ("%s %s" % [String(card.get("hire_hint", "")), purse_hint]), "enabled": open and have >= cost})
	zzt = LoadTrace.zz(zzt, "valley_water.gd card_choices:372")
	out.append({"id": "buy", "text": String(card.get("buy", "")).format({"price": int(sk.get("price_cp", 90))}),
		"hint": line("shut") if not open else ("%s %s" % [String(card.get("buy_hint", "")), purse_hint]),
		"enabled": open and have >= int(sk.get("price_cp", 90))})
	zzt = LoadTrace.zz(zzt, "valley_water.gd card_choices:375")
	out.append({"id": "leave", "text": String(card.get("leave", "Leave")), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_water.gd card_choices:376")
	return out


## The card's choice `choice_id` for `slot` (the buttons call this): {ok, line, boat_id?}.
func choose(slot: int, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sk := skiff()
	zzt = LoadTrace.zz(zzt, "valley_water.gd choose:382")
	match choice_id:
		"hire":
			if not boatwright_open():
				return {"ok": false, "line": line("shut")}
			if hires.has(slot):
				return {"ok": false, "line": line("have_boat")}
			var fee := int(sk.get("hire_cp", 6))
			var dep := int(sk.get("deposit_cp", 20))
			if _purse(slot) < fee + dep:
				return {"ok": false, "line": line("short")}
			var bid := _new_boat(slot, String(sk.get("name", "River Skiff")))
			if bid == 0:
				return {"ok": false, "line": ""}
			_credit(slot, -(fee + dep))
			hires[slot] = {"boat_id": bid, "deposit_cp": dep}
			boat_hired.emit(slot, bid)
			return {"ok": true, "line": line("hire"), "boat_id": bid, "paid": fee + dep}
		"buy":
			if not boatwright_open():
				return {"ok": false, "line": line("shut")}
			var price := int(sk.get("price_cp", 90))
			if _purse(slot) < price:
				return {"ok": false, "line": line("short")}
			var bid2 := _new_boat(slot, String(sk.get("name", "River Skiff")))
			if bid2 == 0:
				return {"ok": false, "line": ""}
			_credit(slot, -price)
			boat_bought.emit(slot, bid2)
			return {"ok": true, "line": line("bought"), "boat_id": bid2, "paid": price}
		"return":
			if not hires.has(slot):
				return {"ok": false, "line": ""}
			var h: Dictionary = hires[slot]
			var bid3 := int(h["boat_id"])
			if aboard.has(slot) or not is_at_jetty(bid3):
				return {"ok": false, "line": String(section("card").get("return_hint", ""))}
			var rb := rowboats()
			if rb != null and rb.has_boat(bid3):
				rb.remove_boat(bid3)
			hires.erase(slot)
			_credit(slot, int(h.get("deposit_cp", 0)))
			_sync_boats()
			boat_returned.emit(slot, bid3)
			return {"ok": true, "line": line("returned"), "refund": int(h.get("deposit_cp", 0))}
	zzt = LoadTrace.zz(zzt, "valley_water.gd choose:426")
	return {"ok": false, "line": ""}


func open_card(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_water.gd open_card:431")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "BoatCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_water.gd open_card:437")
	_card.bind(host.get("hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd open_card:438")
	_present_card({})
	zzt = LoadTrace.zz(zzt, "valley_water.gd open_card:439")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _present_card(notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var card := section("card")
	zzt = LoadTrace.zz(zzt, "valley_water.gd _present_card:449")
	var sk := skiff()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _present_card:450")
	_card.present({
		"title": String(card.get("title", "")),
		"subtitle": String(card.get("subtitle", "")),
		"body": line("greet") if boatwright_open() else line("shut"),
		"facts": [{"k": String(sk.get("name", "")), "v": "%d / %d" % [int(sk.get("hire_cp", 6)), int(sk.get("price_cp", 90))]}],
		"notice": notice,
		"choices": card_choices(_card_slot),
		"show_hints": true,
		"realm_material": "forge_iron",
	})


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _on_card_choice:466")
	var out := choose(_card_slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _on_card_choice:467")
	if bool(out.get("ok", false)):
		_card.dismiss()
		_toast(String(out.get("line", "")))
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _on_card_choice:471")
	_present_card({"title": String(section("card").get("title", "")), "text": String(out.get("line", ""))})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ boarding, rowing, landing

func is_at_jetty(bid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd is_at_jetty:483")
	if rb == null or not rb.has_boat(bid):
		return false
	zzt = LoadTrace.zz(zzt, "valley_water.gd is_at_jetty:485")
	var p: Vector3 = rb.state_of_boat(bid)["pos"]
	zzt = LoadTrace.zz(zzt, "valley_water.gd is_at_jetty:486")
	return Vector2(p.x - MOOR_AT.x, p.z - MOOR_AT.y).length() <= rf("row", "jetty_reach_m", 4.0)


func is_aboard(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return aboard.has(slot)


## Whether the slot's player can board `bid` now: {ok, error}.
func can_board(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:496")
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:497")
	if a == null or rb == null or not rb.has_boat(bid):
		return {"ok": false, "error": "no_boat"}
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:499")
	if aboard.has(slot) or rb.boat_of_slot(slot) >= 0:
		return {"ok": false, "error": "aboard"}
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:501")
	var st := rb.state_of_boat(bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:502")
	if int(st["owner_slot"]) != slot:
		return {"ok": false, "error": "not_owned"}
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:504")
	if bool(st["sunk"]):
		return {"ok": false, "error": "sunk"}
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:506")
	if a.is_down() or a.dead or a.is_riding() or a.fsm.is_busy():
		return {"ok": false, "error": "busy"}
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:508")
	var p: Vector3 = st["pos"]
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:509")
	var d := Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length()
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:510")
	if d > rf("row", "board_reach_m", 3.0) or absf(a.global_position.y - p.y) > 2.5:
		return {"ok": false, "error": "too_far", "distance_m": d}
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:512")
	if ValleyWeIce.over_pond(p) and ValleyWeIce.state(_session()) != "":
		return {"ok": false, "error": "ice"}      # cloud WE
	zzt = LoadTrace.zz(zzt, "valley_water.gd can_board:514")
	return {"ok": true, "error": ""}


func board(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := can_board(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd board:519")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "valley_water.gd board:521")
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd board:522")
	rb.unmoor_boat(bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd board:523")
	var r := rb.board_boat(bid, slot, &"rower")
	zzt = LoadTrace.zz(zzt, "valley_water.gd board:524")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", ""))}
	zzt = LoadTrace.zz(zzt, "valley_water.gd board:526")
	_seat(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd board:527")
	boarded.emit(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd board:528")
	return {"ok": true, "error": ""}


func _seat(slot: int, bid: int) -> void:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:533")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:535")
	var c := _carrier(bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:536")
	_saved_layers[a.get_instance_id()] = [a.collision_layer, a.collision_mask]
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:537")
	a.collision_layer = 0
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:538")
	a.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:539")
	a.command(&"sit", {"pose": &""})
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:540")
	a.velocity = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:541")
	a.carrier = c
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:542")
	c.rider = a
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:543")
	aboard[slot] = bid
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:544")
	_stow_hands(true)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _seat:545")
	place_rider(c)


## Play review item 29: the rower's weapon and shield are put away while he is at the oars, taken up on landing.
func _stow_hands(on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"set_hands_stowed"):
		host.call(&"set_hands_stowed", &"boat", on)


## The rower on his seat (the boat's origin is its keel; he faces the bow, the oars to either side).
func place_rider(c: BoatCarrier) -> void:
	var zzt := Time.get_ticks_usec()
	var a := c.rider
	zzt = LoadTrace.zz(zzt, "valley_water.gd place_rider:557")
	if a == null or not is_instance_valid(a) or not a.is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd place_rider:559")
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd place_rider:560")
	if rb == null or not rb.has_boat(c.boat_id):
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd place_rider:562")
	var st := rb.state_of_boat(c.boat_id)
	zzt = LoadTrace.zz(zzt, "valley_water.gd place_rider:563")
	var yaw := float(st["yaw"])
	zzt = LoadTrace.zz(zzt, "valley_water.gd place_rider:564")
	a.global_transform = Transform3D(Basis(Vector3.UP, yaw), (st["pos"] as Vector3) + Vector3(0.0, rf("row", "seat_m", 0.25), 0.0))
	zzt = LoadTrace.zz(zzt, "valley_water.gd place_rider:565")
	a.velocity = st["vel"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_water.gd place_rider:566")
	a.face_yaw = yaw
	zzt = LoadTrace.zz(zzt, "valley_water.gd place_rider:567")
	if a.anim != null:
		a.anim.ride_gait = &"halt"
		a.anim.ride_phase = 0.0
		a.anim.ride_turn = 0.0


func _release_rider(slot: int, take_up_arms := true) -> void:
	var zzt := Time.get_ticks_usec()
	var bid := int(aboard.get(slot, 0))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _release_rider:575")
	var c: BoatCarrier = _carriers.get(bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _release_rider:576")
	if c != null and is_instance_valid(c):
		c.rider = null
	zzt = LoadTrace.zz(zzt, "valley_water.gd _release_rider:578")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _release_rider:579")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _release_rider:581")
	if take_up_arms:
		_stow_hands(false)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _release_rider:583")
	a.carrier = null
	zzt = LoadTrace.zz(zzt, "valley_water.gd _release_rider:584")
	a.velocity = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_water.gd _release_rider:585")
	var saved: Variant = _saved_layers.get(a.get_instance_id())
	zzt = LoadTrace.zz(zzt, "valley_water.gd _release_rider:586")
	if saved is Array:
		a.collision_layer = int((saved as Array)[0])
		a.collision_mask = int((saved as Array)[1])
		_saved_layers.erase(a.get_instance_id())


## The oars for a stroke toward world direction `md` (the movement actions as the controller sends them) from a boat
## heading `yaw`: [left, right] in -1..1. Forward pulls both; steering pulls one harder (left over right turns the bow
## to +yaw, RowboatSim); straight back backs water.
static func oars_for(md: Vector3, yaw: float, turn_k := 0.9, back := -0.6) -> Array[float]:
	var zzt := Time.get_ticks_usec()
	var d := Vector3(md.x, 0.0, md.z)
	zzt = LoadTrace.zz(zzt, "valley_water.gd oars_for:597")
	if d.length() < 0.1:
		return [0.0, 0.0]
	zzt = LoadTrace.zz(zzt, "valley_water.gd oars_for:599")
	d = d.normalized()
	zzt = LoadTrace.zz(zzt, "valley_water.gd oars_for:600")
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	zzt = LoadTrace.zz(zzt, "valley_water.gd oars_for:601")
	var along := d.dot(fwd)
	zzt = LoadTrace.zz(zzt, "valley_water.gd oars_for:602")
	if along < -0.7:
		return [back, back]
	zzt = LoadTrace.zz(zzt, "valley_water.gd oars_for:604")
	var err := wrapf(atan2(d.x, d.z) - yaw, -PI, PI)
	zzt = LoadTrace.zz(zzt, "valley_water.gd oars_for:605")
	var base := clampf(along, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_water.gd oars_for:606")
	var turn := clampf(err * turn_k, -1.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_water.gd oars_for:607")
	return [clampf(base + turn, -1.0, 1.0), clampf(base - turn, -1.0, 1.0)]


## Where the slot's rower may step out of `bid`: the jetty head when the boat lies at the mooring, else the nearest
## dry, walkable bank within land_reach_m of the hull. Vector3.INF: nowhere.
func landing_spot(bid: int) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd landing_spot:614")
	if rb == null or not rb.has_boat(bid):
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_water.gd landing_spot:616")
	var p: Vector3 = rb.state_of_boat(bid)["pos"]
	zzt = LoadTrace.zz(zzt, "valley_water.gd landing_spot:617")
	if is_at_jetty(bid):
		return Vector3(JETTY_STEP.x, world.ground_y_at(JETTY_STEP.x, JETTY_STEP.y) + 0.02, JETTY_STEP.y)
	zzt = LoadTrace.zz(zzt, "valley_water.gd landing_spot:619")
	var reach := rf("row", "land_reach_m", 3.5)
	zzt = LoadTrace.zz(zzt, "valley_water.gd landing_spot:620")
	var best := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_water.gd landing_spot:621")
	var best_d := INF
	zzt = LoadTrace.zz(zzt, "valley_water.gd landing_spot:622")
	for r in [1.25, 2.0, 2.75, reach]:
		for k in 16:
			var a := TAU * float(k) / 16.0
			var q := Vector2(p.x, p.z) + Vector2(cos(a), sin(a)) * float(r)
			if not _dry_walkable(q):
				continue
			var gy := world.ground_y_at(q.x, q.y)
			if absf(gy - p.y) > 2.0:
				continue
			var d := float(r)
			if d < best_d:
				best_d = d
				best = Vector3(q.x, gy + 0.02, q.y)
		if best.is_finite():
			return best
	zzt = LoadTrace.zz(zzt, "valley_water.gd landing_spot:637")
	return best


func disembark(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not aboard.has(slot):
		return {"ok": false, "error": "not_aboard"}
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:643")
	var bid := int(aboard[slot])
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:644")
	var at := landing_spot(bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:645")
	if not at.is_finite():
		_toast(prompt("no_bank"))
		return {"ok": false, "error": "no_bank"}
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:648")
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:649")
	var at_jetty := is_at_jetty(bid)
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:650")
	rb.disembark_boat(bid, slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:651")
	if at_jetty:
		var st := rb.state_of_boat(bid)
		rb.place_boat(bid, Vector3(MOOR_AT.x, (st["pos"] as Vector3).y, MOOR_AT.y), MOOR_YAW)
		rb.moor_boat(bid, DOCK_ID, Vector3(MOOR_AT.x, (st["pos"] as Vector3).y, MOOR_AT.y))
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:655")
	_release_rider(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:656")
	aboard.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:657")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:658")
	if a != null:
		if world != null:
			world.teleport_player(a, at)
		else:
			a.global_position = at
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:663")
	landings += 1
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:664")
	landed.emit(slot, bid, at)
	zzt = LoadTrace.zz(zzt, "valley_water.gd disembark:665")
	return {"ok": true, "error": "", "at": at, "jetty": at_jetty}


func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if world == null or dt <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _physics_process:671")
	var rb := rowboats()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _physics_process:672")
	if rb == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _physics_process:674")
	var wq := Callable(world, &"query_water_y")
	zzt = LoadTrace.zz(zzt, "valley_water.gd _physics_process:675")
	var turn_k := rf("row", "oar_turn", 0.9)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _physics_process:676")
	var back := rf("row", "back_oar", -0.6)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _physics_process:677")
	for bid: int in rb.boat_ids():
		var st := rb.state_of_boat(bid)
		if bool(st["sunk"]) and int(st["rower_slot"]) < 0 and (st["passenger_slots"] as Array).is_empty() and not _carriers.has(bid):
			continue
		var oars: Array[float] = [0.0, 0.0]
		var rs := int(st["rower_slot"])
		if rs >= 0 and int(aboard.get(rs, 0)) == bid:
			var a := _actor(rs)
			if a != null:
				oars = oars_for(a.move_dir, float(st["yaw"]), turn_k, back)
		var prev: Vector3 = st["pos"]
		rb.step_boat(bid, dt, oars[0], oars[1], null, Vector2.ZERO, wq)
		var ns := rb.state_of_boat(bid)
		var np: Vector3 = ns["pos"]
		if not bool(ns["sunk"]) and not is_finite(world.query_water_y(np)) and is_finite(world.query_water_y(prev)):
			rb.place_boat(bid, Vector3(prev.x, np.y, prev.z), float(ns["yaw"]))   # the bank stops her
			np = Vector3(prev.x, np.y, prev.z)
		var c := _carrier(bid)
		c.global_transform = Transform3D(Basis(Vector3.UP, float(ns["yaw"])), np)
	# Anyone the sim put out of a boat (swamped) is set loose here.
	zzt = LoadTrace.zz(zzt, "valley_water.gd _physics_process:697")
	for slot_v: Variant in aboard.keys():
		var slot := int(slot_v)
		if rb.boat_of_slot(slot) != int(aboard[slot]):
			_release_rider(slot)
			aboard.erase(slot)
			_toast(prompt("sunk"))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _physics_process:703")
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_water.gd _physics_process:704")
	if _accum >= TICK_S:
		var step := _accum
		_accum = 0.0
		_tick_swim(_slot(), step)


## The words follow the body every frame, after it has moved (ValleyKeyGate.put_words).
func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if world != null and rowboats() != null:
		_sync_prompt()


# ------------------------------------------------------------------ swimming rules

## The valley's swimming rules for `slot` over `dt` seconds (see the class doc).
func _tick_swim(slot: int, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _tick_swim:721")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _tick_swim:722")
	if sess == null or sess.swim == null or a == null or not sess.swim.has_slot(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _tick_swim:724")
	var sst := sess.swim.state_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _tick_swim:725")
	var swimming := bool(sst.get("swimming", false))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _tick_swim:726")
	if swimming and a.vitals != null:
		var cost := rf("swim", "stroke_cost", 3.0) if a.move_dir.length_squared() > 0.01 else rf("swim", "tread_cost", 0.6)
		a.vitals.spend(cost * dt)
		if a.vitals.stamina <= 5.0:
			_warn(slot, "tired", prompt("tired"))
		elif a.vitals.stamina > 30.0:
			_warned.erase("%d:tired" % slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _tick_swim:733")
	var breath := float(sst.get("breath", 100.0))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _tick_swim:734")
	var under := bool(sst.get("head_under", false))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _tick_swim:735")
	if under and breath < rf("swim", "warn_breath", 35.0):
		_warn(slot, "breath", prompt("breath"))
	elif breath > rf("swim", "warn_breath", 35.0):
		_warned.erase("%d:breath" % slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _tick_swim:739")
	if breath <= 0.0 and under and a.vitals != null and not a.is_down():
		_choke(slot, a, float(sst.get("water_y", a.global_position.y)), dt)
	elif not under and _gasp_lock.has(slot):
		_gasp_lock.erase(slot)
		if not a.is_down():
			gasps += 1
			_toast(prompt("gasp"))
			gasped.emit(slot)


## No breath and the head under: the water takes his health until he is up; at none left it has beaten him. The fall is
## the actor's own (defeat.json's "environment": down, or dead in a permadeath journey); what comes of it is `rescue`.
func _choke(slot: int, a: RigActor, water_y: float, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not _gasp_lock.has(slot):
		_gasp_lock[slot] = true
		_toast(prompt("choke"))
	zzt = LoadTrace.zz(zzt, "valley_water.gd _choke:755")
	a.vitals.hp -= rf("swim", "choke_hp_s", 14.0) * dt
	zzt = LoadTrace.zz(zzt, "valley_water.gd _choke:756")
	if a.vitals.hp > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _choke:758")
	drowned[slot] = a.global_position
	zzt = LoadTrace.zz(zzt, "valley_water.gd _choke:759")
	if is_finite(water_y):                       # he comes up, and lies on the water until somebody has him
		a.global_position.y = water_y - SwimController.BODY_HEIGHT * SwimController.TARGET_FLOAT_FRAC
	zzt = LoadTrace.zz(zzt, "valley_water.gd _choke:761")
	a.velocity = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_water.gd _choke:762")
	a._fall({"attacker": null, "family": &"water", "kind": &"environment", "dtype": "crush", "zone": &"torso"}, Vector3.ZERO, 0)


## The plan for a defeat by the water (LivingValley._wake_from_defeat): who pulled him out, where he wakes and what it
## cost him; `plan` itself for any other defeat.
static func rescue(p_host: Node, plan: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := p_host.get_node_or_null(NODE_NAME) as ValleyWater
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:769")
	var slot := w._slot() if w != null else -1
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:770")
	if w == null or not w.drowned.has(slot):
		return plan
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:772")
	var at: Vector3 = w.drowned[slot]
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:773")
	w.drowned.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:774")
	var s := w._session()
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:775")
	var have := s.surfaces.coin_of(slot) if s != null and s.surfaces != null else 0
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:776")
	var cost := rescue_price(have)
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:777")
	var wade := w.post_pos.is_finite() and at.distance_to(w.post_pos) <= w.rf("swim", "rescue_reach_m", 160.0)
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:778")
	var out := {"outcome": &"rescued", "victor": &"water", "hours": int(w.rf("swim", "rescue_hours", 3.0)), "hp": w.rf("swim", "rescue_hp", 0.3), "coin_taken": cost,
		"wound": &"", "wound_chance": 0.0, "wound_text": "", "text": prompt("rescue_poor") if cost <= 0 else VoiceWords.fill(prompt("rescue_wade" if wade else "rescue_far"), {"paid": VoiceWords.money(cost)})}
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:780")
	if wade:
		out["wake_at"] = w.post_pos
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue:782")
	return out


static func rescue_price(purse: int) -> int:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = data().get("swim", {})
	zzt = LoadTrace.zz(zzt, "valley_water.gd rescue_price:787")
	return clampi(int(c.get("rescue_cp", 12)) + int(float(maxi(0, purse)) * float(c.get("rescue_share", 0.05))), 0, mini(maxi(0, purse), int(c.get("rescue_max_cp", 60))))


func _warn(slot: int, kind: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var k := "%d:%s" % [slot, kind]
	zzt = LoadTrace.zz(zzt, "valley_water.gd _warn:792")
	if _warned.has(k):
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _warn:794")
	_warned[k] = true
	zzt = LoadTrace.zz(zzt, "valley_water.gd _warn:795")
	_toast(text)


# ------------------------------------------------------------------ interact, prompts

## What the interact key reaches for `slot`: {"kind": "land" | "board" (with "boat") | "post", "distance_m"}, {}.
## Cloud Z: what this system would answer the interact key with, unless the valley's own pick is nearer (ValleyKeyGate).
func interact_target(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := _own_interact_target(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd interact_target:804")
	if not t.is_empty() and ValleyKeyGate.yields(host, float(t.get("distance_m", 0.0)), "boats"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_water.gd interact_target:806")
	return t


func _own_interact_target(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if aboard.has(slot):
		return {"kind": "land", "boat": aboard[slot], "distance_m": 0.0}
	zzt = LoadTrace.zz(zzt, "valley_water.gd _own_interact_target:812")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _own_interact_target:813")
	if a == null or world == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_water.gd _own_interact_target:815")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_water.gd _own_interact_target:816")
	var best_d := INF
	zzt = LoadTrace.zz(zzt, "valley_water.gd _own_interact_target:817")
	for bid: int in boats_of(slot):
		var may := can_board(slot, bid)
		if bool(may["ok"]) or String(may["error"]) == "ice":
			var p: Vector3 = rowboats().state_of_boat(bid)["pos"]
			var d := Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length()
			if d < best_d:
				best_d = d
				best = {"kind": "board" if bool(may["ok"]) else "iced", "boat": bid, "distance_m": d}
	zzt = LoadTrace.zz(zzt, "valley_water.gd _own_interact_target:825")
	if post_pos.is_finite() and not a.is_riding():
		var dp := Vector2(a.global_position.x - post_pos.x, a.global_position.z - post_pos.z).length()
		if dp <= POST_REACH_M and absf(a.global_position.y - post_pos.y) < 2.5 and dp < best_d:
			best = {"kind": "post", "distance_m": dp}
	zzt = LoadTrace.zz(zzt, "valley_water.gd _own_interact_target:829")
	return best


## The interact key for `slot`; true when it was ours.
func try_interact(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var t := interact_target(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd try_interact:835")
	match String(t.get("kind", "")):
		"land":
			disembark(slot)
			return true
		"board":
			board(slot, int(t["boat"]))
			return true
		"iced":
			_toast(ValleyRoadTravel.word("ice_boat"))
			return true
		"post":
			open_card(slot)
			return true
	zzt = LoadTrace.zz(zzt, "valley_water.gd try_interact:848")
	return false


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or world == null or not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _unhandled_input:854")
	if not event.is_action_pressed(&"interact", false, true):
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _unhandled_input:856")
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _unhandled_input:858")
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _unhandled_input:860")
	if bool(host.get("_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _unhandled_input:862")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _unhandled_input:863")
	var vm := host.get_node_or_null(ValleyMounts.NODE_NAME) as ValleyMounts
	zzt = LoadTrace.zz(zzt, "valley_water.gd _unhandled_input:864")
	if vm != null and not aboard.has(slot) and (vm.is_mounted(slot) or not vm.interact_target(slot).is_empty()):
		return                           # the horse's key first
	zzt = LoadTrace.zz(zzt, "valley_water.gd _unhandled_input:866")
	if try_interact(slot):
		get_viewport().set_input_as_handled()


func prompt_for(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	match String(interact_target(slot).get("kind", "")):
		"land":
			var bid := int(aboard[slot])
			if is_at_jetty(bid):
				return "[@interact] %s" % prompt("moor")
			return "[@interact] %s" % prompt("disembark")
		"board":
			return "[@interact] %s" % prompt("board")
		"iced":
			return ValleyRoadTravel.word("ice_boat")
		"post":
			return "[@interact] %s" % prompt("post")
	zzt = LoadTrace.zz(zzt, "valley_water.gd prompt_for:883")
	return ""


func _sync_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	var txt := prompt_for(_slot())
	zzt = LoadTrace.zz(zzt, "valley_water.gd _sync_prompt:888")
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _sync_prompt:889")
	last_prompt = txt


func _clear_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	if not _prompt_owned:
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clear_prompt:895")
	_prompt_owned = false
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clear_prompt:896")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_water.gd _clear_prompt:897")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"clear_prompt"):
		(h as Object).call(&"clear_prompt")


func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_water.gd _toast:904")
	last_toast = text
	zzt = LoadTrace.zz(zzt, "valley_water.gd _toast:905")
	toast_log.append(text)
	zzt = LoadTrace.zz(zzt, "valley_water.gd _toast:906")
	if toast_log.size() > 8:
		toast_log.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_water.gd _toast:908")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_water.gd _toast:909")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ saving

## The slot's hire record (ValleyWaterSave `hire`).
func capture_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not hires.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_water.gd capture_slot:919")
	var h: Dictionary = hires[slot]
	zzt = LoadTrace.zz(zzt, "valley_water.gd capture_slot:920")
	return {"boat_id": int(h["boat_id"]), "deposit_cp": int(h.get("deposit_cp", 0))}


## Puts back what a load read for `slot`: the hire; and whoever was aboard is seated again (_sync_boats).
func apply_restored(slot: int, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if aboard.has(slot):
		_release_rider(slot)
		aboard.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd apply_restored:928")
	hires.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_water.gd apply_restored:929")
	if not d.is_empty():
		hires[slot] = {"boat_id": int(d["boat_id"]), "deposit_cp": int(d.get("deposit_cp", 0))}
