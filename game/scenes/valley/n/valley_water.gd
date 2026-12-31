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
##     He is warned before that, and told when his armour drags him down.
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
static var planted := ""               # tests only: "one_told": one neighbour has heard of a rescue and no other, as it was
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
var drowned: Dictionary = {}         # slot -> where the water beat him, until he is told what came of it
var _had_out: Dictionary = {}        # slot -> true from the plan of his rescue until he is set down on dry land
var _fight_told: Dictionary = {}     # slot -> true while the fight he was told of goes on
var _gasp_lock: Dictionary = {}      # slot -> true until breath is back
const COUGH_S := 2.5                 # he bobs at the surface as he comes up: that is one cough, not one for each wave over his face
var _cough_t: Dictionary = {}        # slot -> seconds until he can cough again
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
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyWater:
		return n as ValleyWater
	var nw := ValleyWater.new()
	nw.name = NODE_NAME
	nw.host = p_host
	p_host.add_child(nw)
	return nw


static func data() -> Dictionary:
	return AiData.load_doc(DATA)


static func section(key: String) -> Dictionary:
	return data().get(key, {}) as Dictionary


static func rf(sec: String, key: String, fallback := 0.0) -> float:
	return float(section(sec).get(key, fallback))


static func prompt(key: String) -> String:
	return String(section("prompts").get(key, ""))


static func line(key: String) -> String:
	return String((section("boatwright").get("lines", {}) as Dictionary).get(key, ""))


static func skiff() -> Dictionary:
	return (section("boats").get("skiff", {}) as Dictionary)


func _slot() -> int:
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	if host == null or slot != _slot():
		return null
	var a: Variant = host.get("player_actor")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func rowboats() -> RowboatSim:
	var sess := _session()
	return sess.livelihoods.rowboats if (sess != null and sess.livelihoods != null) else null


# ------------------------------------------------------------------ building

var _stale := false                   # the ground under it is another (ValleyWorld.ground_is_another)


func _on_ground() -> void:
	_stale = true
	build.call_deferred(world, visuals)


## Places the post and the boats' carriers on `p_world` (idempotent per world), wires the save capture and puts back
## what the last load restored.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world == null or p_world.landscape == null:
		return
	var sess := _session()
	var ad := ValleyWaterSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_boats = Callable(self, &"capture_slot")
		ad.capture_body = Callable(self, &"capture_body")
	InventoryScreen.water_near_fn = water_near
	if not p_world.ground_is_another.is_connected(_on_ground):
		p_world.ground_is_another.connect(_on_ground)
	if p_world != world or _stale:
		_clear()
		_stale = false
		world = p_world
		visuals = p_visuals
		post_pos = _find_post()
		if visuals:
			_build_post_visual()
	if ad != null and ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		var body: Variant = ad.take_restored(_slot(), "body")
		restore_body(_slot(), body as Dictionary if body is Dictionary else {})
		var r: Variant = ad.take_restored(_slot(), "hire")
		apply_restored(_slot(), r as Dictionary if r is Dictionary else {})
	_sync_boats()
	ValleySaddle.of(host).build()            # the horse's gear and fighting from the saddle (same lane)


func _clear() -> void:
	for slot: Variant in aboard.keys():
		_release_rider(int(slot))
	aboard.clear()
	for c in get_children():
		remove_child(c)
		c.free()
	_carriers.clear()
	_card = null
	_post_node = null


## Cloud X (LOOK_1 no. 4): is there water within WATER_NEAR_M of this player? The pack speaks of swimming only then.
const WATER_NEAR_M := 20.0

func water_near(slot: int) -> bool:
	var a := _actor(slot)
	if a == null or world == null or not is_instance_valid(world):
		return false
	var at := a.global_position
	for r: float in [0.0, WATER_NEAR_M * 0.5, WATER_NEAR_M]:
		for k in (1 if r == 0.0 else 12):
			if is_finite(world.query_water_y(at + Vector3(cos(TAU * k / 12.0), 0.0, sin(TAU * k / 12.0)) * r)):
				return true
	return false


func _exit_tree() -> void:
	if InventoryScreen.water_near_fn == Callable(self, &"water_near"):
		InventoryScreen.water_near_fn = Callable()
	var sess := _session()
	var ad := ValleyWaterSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_boats = Callable()
		ad.capture_body = Callable()
	for slot: Variant in aboard.keys():
		_release_rider(int(slot), false)      # the valley is going: nothing to take up again
	aboard.clear()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_clear_prompt()


## The post's spot: dry, walkable ground by the jetty's landward end (searched out from POST_WANT).
func _find_post() -> Vector3:
	for r in [0.0, 0.75, 1.5, 2.25, 3.0]:
		for k in 8:
			var a := TAU * float(k) / 8.0
			var p := POST_WANT + Vector2(cos(a), sin(a)) * float(r)
			if _dry_walkable(p):
				return Vector3(p.x, world.ground_y_at(p.x, p.y), p.y)
	return Vector3(POST_WANT.x, world.ground_y_at(POST_WANT.x, POST_WANT.y), POST_WANT.y)


func _dry_walkable(p: Vector2) -> bool:
	var gy := world.ground_y_at(p.x, p.y)
	var q := Vector3(p.x, gy, p.y)
	if not world.is_walkable(q):
		return false
	var wy := world.query_water_y(q)
	return not is_finite(wy) or wy - gy < 0.45


func _inland() -> float:
	return StandIns.yaw_to(post_pos, Vector3(0.0, 0.0, 0.0))


## Where Osric Wade stands: beside his post, his back to the water.
func wade_pos() -> Vector3:
	var inland := _inland()
	return post_pos + Vector3(cos(inland), 0.0, -sin(inland)) * 1.25


## Where he lays down whom he has had out of the water: before his own feet, clear of the post and of whatever stands about,
## with a step of ground round it.
func beside_wade() -> Vector3:
	var by := wade_pos()
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state if world.is_inside_tree() else null
	for r: float in [2.0, 2.6, 3.2]:
		for off: float in [0.35, 0.0, 0.7, -0.35, 1.1, -0.7]:           # (first the side away from the post)
			var yaw := _inland() + off
			var p := by + Vector3(sin(yaw), 0.0, cos(yaw)) * r
			p.y = float(world.ground_y_at(p.x, p.z))
			if Vector2(p.x - post_pos.x, p.z - post_pos.z).length() < 1.8 or absf(p.y - post_pos.y) > 0.8 or not _dry_walkable(Vector2(p.x, p.z)):
				continue
			if space != null:
				var qp := PhysicsShapeQueryParameters3D.new()
				var room := CylinderShape3D.new()
				room.radius = 0.8
				room.height = 1.2
				qp.shape = room
				qp.collision_mask = 1
				qp.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, 1.15, 0.0))
				if not space.intersect_shape(qp, 1).is_empty():
					continue
			return p
	return post_pos


func _build_post_visual() -> void:
	if not StandIns.shown():
		return
	var si := StandIns.new()
	si.name = "WadePost"
	si.host = host
	_post_node = si
	add_child(si)
	var inland := _inland()
	si.prop("boat_hire", StandIns.low_ground(world, post_pos), inland, true)
	si.person("osric_wade", {"role": &"fisher", "sex": &"m", "age_band": &"adult"}, StandIns.low_ground(world, wade_pos()), inland, &"idle_look", &"pail")


func _carrier(bid: int) -> BoatCarrier:
	var c: BoatCarrier = _carriers.get(bid)
	if c != null and is_instance_valid(c):
		return c
	c = BoatCarrier.new()
	c.name = "Boat%d" % bid
	c.water = self
	c.boat_id = bid
	add_child(c)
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
	_carriers[bid] = c
	return c


## Carriers for the boats there are, none for the boats there are not; each set where its boat is.
func _sync_boats() -> void:
	var rb := rowboats()
	if rb == null:
		return
	var ids := rb.boat_ids()
	for bid_v: Variant in _carriers.keys():
		if not (int(bid_v) in ids):
			var c: BoatCarrier = _carriers[bid_v]
			if is_instance_valid(c):
				remove_child(c)
				c.free()
			_carriers.erase(bid_v)
	for bid: int in ids:
		var st := rb.state_of_boat(bid)
		var c := _carrier(bid)
		c.global_transform = Transform3D(Basis(Vector3.UP, float(st["yaw"])), st["pos"] as Vector3)
		var rs := int(st["rower_slot"])
		if rs >= 0 and not aboard.has(rs) and _actor(rs) != null:
			_seat(rs, bid)               # a load put the rower back in his seat


# ------------------------------------------------------------------ the boatwright

func _clock_minute() -> int:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).clock != null:
		return (ai as AiDirector).clock.minute_of_day()
	return 12 * 60


func boatwright_open() -> bool:
	var bw := section("boatwright")
	return AiData.in_window(_clock_minute(), AiData.parse_hm(String(bw.get("open_hm", "06:00"))), AiData.parse_hm(String(bw.get("close_hm", "20:00"))))


## The boats `slot` owns (bought or hired) that are still afloat or ashore, not sunk.
func boats_of(slot: int) -> Array[int]:
	var out: Array[int] = []
	var rb := rowboats()
	if rb == null:
		return out
	for bid: int in rb.boat_ids():
		var st := rb.state_of_boat(bid)
		if int(st["owner_slot"]) == slot and not bool(st["sunk"]):
			out.append(bid)
	return out


func _purse(slot: int) -> int:
	var sess := _session()
	if sess == null or sess.surfaces == null or not sess.surfaces.has_player(slot):
		return -1
	if sess.purse != null:
		sess.purse.reconcile(slot)
	return sess.surfaces.coin_of(slot)


## Moves `delta` copper into the one purse (negative pays out), then reconciles every mirror (as ValleyMounts.buy_horse).
func _credit(slot: int, delta: int) -> void:
	var sess := _session()
	sess.surfaces.credit_coin(slot, delta)
	if sess.purse != null:
		sess.purse.reconcile(slot)
	var deeds: Variant = sess.get(&"deeds")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


func _new_boat(slot: int, boat_name: String) -> int:
	var rb := rowboats()
	var bid := 1
	for b: int in rb.boat_ids():
		bid = maxi(bid, b + 1)
	var wy := world.query_water_y(Vector3(MOOR_AT.x, world.water_level, MOOR_AT.y))
	var y := (wy if is_finite(wy) else world.water_level) - 0.2
	var r := rb.spawn_boat(bid, slot, Vector3(MOOR_AT.x, y, MOOR_AT.y), MOOR_YAW, boat_name, float(skiff().get("max_cargo_kg", 160.0)))
	if not bool(r.get("ok", false)):
		return 0
	rb.moor_boat(bid, DOCK_ID, Vector3(MOOR_AT.x, y, MOOR_AT.y))
	_sync_boats()
	return bid


## The card's offers for `slot`: [{id, text, hint, enabled}].
func card_choices(slot: int) -> Array:
	var card := section("card")
	var sk := skiff()
	var have := _purse(slot)
	var open := boatwright_open()
	var out: Array = []
	var purse_hint := String(card.get("purse", "")).format({"have": have})
	if _to_thank(slot):
		out.append({"id": "thank", "text": String(card.get("thank", "")), "hint": String(card.get("thank_hint", "")), "enabled": true})
	if hires.has(slot):
		var bid := int((hires[slot] as Dictionary)["boat_id"])
		var at_jetty := is_at_jetty(bid)
		out.append({"id": "return", "text": String(card.get("return", "")), "hint": String(card.get("return_hint", "")) if not at_jetty else purse_hint,
			"enabled": at_jetty and not aboard.has(slot)})
	else:
		var cost := int(sk.get("hire_cp", 6)) + int(sk.get("deposit_cp", 20))
		out.append({"id": "hire", "text": String(card.get("hire", "")).format({"fee": int(sk.get("hire_cp", 6)), "deposit": int(sk.get("deposit_cp", 20))}),
			"hint": line("shut") if not open else ("%s %s" % [String(card.get("hire_hint", "")), purse_hint]), "enabled": open and have >= cost})
	out.append({"id": "buy", "text": String(card.get("buy", "")).format({"price": int(sk.get("price_cp", 90))}),
		"hint": line("shut") if not open else ("%s %s" % [String(card.get("buy_hint", "")), purse_hint]),
		"enabled": open and have >= int(sk.get("price_cp", 90))})
	out.append({"id": "leave", "text": String(card.get("leave", "Leave")), "hint": "", "enabled": true})
	return out


## Whether Osric Wade had him out of the water today or yesterday, and he has not thanked him yet.
func _to_thank(slot := -1) -> bool:
	var r := saved_row(slot)
	return not r.is_empty() and not bool(r["thanked"])


## What is kept of it for that day and the next, for `slot` (-1: his who sits here): {day, thanked, told: {who was asked: "folk", "child" or "-"}}, {} else.
## journey["wade_saved"] is a book by slot; a journey saved when it was one row for all gives that row to whoever asks first.
func saved_row(slot := -1) -> Dictionary:
	var s := _session()
	var book: Variant = s.journey.get("wade_saved") if s != null else null
	if not (book is Dictionary):
		return {}
	var k := str(slot if slot >= 0 else _slot())
	if (book as Dictionary).has("day"):
		book = {k: {"day": int(book["day"]), "thanked": bool(book.get("thanked", false)), "told": {"?": "folk"} if bool(book.get("told", false)) else {}}}
		s.journey["wade_saved"] = book
	var r: Variant = (book as Dictionary).get(k)
	return r if r is Dictionary and _day() - int((r as Dictionary).get("day", -9)) in [0, 1] else {}


## The words of the home town's people on it, `key` speaking to `slot`: those who live near have heard, that day and the next, each says it once and
## no two alike. "" for whoever has been asked before, for every fourth, who has something else on their mind, and once the words are spent.
static func heard_line(p_host: Node, slot: int, key: String, child := false) -> String:
	var w := p_host.get_node_or_null(NODE_NAME) as ValleyWater if p_host != null else null
	var r := w.saved_row(slot) if w != null else {}
	if r.is_empty() or key == "":
		return ""
	var told: Dictionary = r["told"]
	if told.has(key) or (planted == "one_told" and not told.is_empty()):
		return ""
	var who := "child" if child else "folk"
	var words: Array = (section("boatwright").get("heard", {}) as Dictionary).get(who, [])
	var n := told.values().count(who)
	told[key] = "-" if told.size() % 4 == 2 or n >= words.size() else who
	return String(words[n]) if told[key] == who else ""


func _day() -> int:
	return floori(TownLife.now_min(host) / 1440.0)


## The card's choice `choice_id` for `slot` (the buttons call this): {ok, line, boat_id?}.
func choose(slot: int, choice_id: String) -> Dictionary:
	var sk := skiff()
	match choice_id:
		"thank":
			if _to_thank(slot):
				saved_row(slot)["thanked"] = true
			return {"ok": false, "line": line("thanked")}      # (his card stays up)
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
	return {"ok": false, "line": ""}


func open_card(slot: int) -> void:
	_card_slot = slot
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "BoatCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get("hud_orchestrator"), slot)
	_present_card({})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _present_card(notice: Dictionary) -> void:
	var card := section("card")
	var sk := skiff()
	_card.present({
		"title": String(card.get("title", "")),
		"subtitle": String(card.get("subtitle", "")),
		"body": line("saved") if _to_thank(_card_slot) else line("greet") if boatwright_open() else line("shut"),
		"facts": [{"k": String(sk.get("name", "")), "v": "%d / %d" % [int(sk.get("hire_cp", 6)), int(sk.get("price_cp", 90))]}],
		"notice": notice,
		"choices": card_choices(_card_slot),
		"show_hints": true,
		"realm_material": "forge_iron",
	})


func _on_card_choice(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	var out := choose(_card_slot, choice_id)
	if bool(out.get("ok", false)):
		_card.dismiss()
		_toast(String(out.get("line", "")))
		return
	_present_card({"title": String(section("card").get("title", "")), "text": String(out.get("line", ""))})


func _on_card_dismissed() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ boarding, rowing, landing

func is_at_jetty(bid: int) -> bool:
	var rb := rowboats()
	if rb == null or not rb.has_boat(bid):
		return false
	var p: Vector3 = rb.state_of_boat(bid)["pos"]
	return Vector2(p.x - MOOR_AT.x, p.z - MOOR_AT.y).length() <= rf("row", "jetty_reach_m", 4.0)


func is_aboard(slot: int) -> bool:
	return aboard.has(slot)


## Whether the slot's player can board `bid` now: {ok, error}.
func can_board(slot: int, bid: int) -> Dictionary:
	var a := _actor(slot)
	var rb := rowboats()
	if a == null or rb == null or not rb.has_boat(bid):
		return {"ok": false, "error": "no_boat"}
	if aboard.has(slot) or rb.boat_of_slot(slot) >= 0:
		return {"ok": false, "error": "aboard"}
	var st := rb.state_of_boat(bid)
	if int(st["owner_slot"]) != slot:
		return {"ok": false, "error": "not_owned"}
	if bool(st["sunk"]):
		return {"ok": false, "error": "sunk"}
	if a.is_down() or a.dead or a.is_riding() or a.fsm.is_busy():
		return {"ok": false, "error": "busy"}
	var p: Vector3 = st["pos"]
	var d := Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length()
	if d > rf("row", "board_reach_m", 3.0) or absf(a.global_position.y - p.y) > 2.5:
		return {"ok": false, "error": "too_far", "distance_m": d}
	if ValleyWeIce.over_pond(p) and ValleyWeIce.state(_session()) != "":
		return {"ok": false, "error": "ice"}      # cloud WE
	return {"ok": true, "error": ""}


func board(slot: int, bid: int) -> Dictionary:
	var chk := can_board(slot, bid)
	if not bool(chk["ok"]):
		return chk
	var rb := rowboats()
	rb.unmoor_boat(bid)
	var r := rb.board_boat(bid, slot, &"rower")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", ""))}
	_seat(slot, bid)
	boarded.emit(slot, bid)
	return {"ok": true, "error": ""}


func _seat(slot: int, bid: int) -> void:
	var a := _actor(slot)
	if a == null:
		return
	var c := _carrier(bid)
	_saved_layers[a.get_instance_id()] = [a.collision_layer, a.collision_mask]
	a.collision_layer = 0
	a.collision_mask = 0
	a.command(&"sit", {"pose": &""})
	a.velocity = Vector3.ZERO
	a.carrier = c
	c.rider = a
	aboard[slot] = bid
	_stow_hands(true)
	place_rider(c)


## Play review item 29: the rower's weapon and shield are put away while he is at the oars, taken up on landing.
func _stow_hands(on: bool) -> void:
	if host != null and host.has_method(&"set_hands_stowed"):
		host.call(&"set_hands_stowed", &"boat", on)


## The rower on his seat (the boat's origin is its keel; he faces the bow, the oars to either side).
func place_rider(c: BoatCarrier) -> void:
	var a := c.rider
	if a == null or not is_instance_valid(a) or not a.is_inside_tree():
		return
	var rb := rowboats()
	if rb == null or not rb.has_boat(c.boat_id):
		return
	var st := rb.state_of_boat(c.boat_id)
	var yaw := float(st["yaw"])
	a.global_transform = Transform3D(Basis(Vector3.UP, yaw), (st["pos"] as Vector3) + Vector3(0.0, rf("row", "seat_m", 0.25), 0.0))
	a.velocity = st["vel"] as Vector3
	a.face_yaw = yaw
	if a.anim != null:
		a.anim.ride_gait = &"halt"
		a.anim.ride_phase = 0.0
		a.anim.ride_turn = 0.0


func _release_rider(slot: int, take_up_arms := true) -> void:
	var bid := int(aboard.get(slot, 0))
	var c: BoatCarrier = _carriers.get(bid)
	if c != null and is_instance_valid(c):
		c.rider = null
	var a := _actor(slot)
	if a == null:
		return
	if take_up_arms:
		_stow_hands(false)
	a.carrier = null
	a.velocity = Vector3.ZERO
	var saved: Variant = _saved_layers.get(a.get_instance_id())
	if saved is Array:
		a.collision_layer = int((saved as Array)[0])
		a.collision_mask = int((saved as Array)[1])
		_saved_layers.erase(a.get_instance_id())


## The oars for a stroke toward world direction `md` (the movement actions as the controller sends them) from a boat
## heading `yaw`: [left, right] in -1..1. Forward pulls both; steering pulls one harder (left over right turns the bow
## to +yaw, RowboatSim); straight back backs water.
static func oars_for(md: Vector3, yaw: float, turn_k := 0.9, back := -0.6) -> Array[float]:
	var d := Vector3(md.x, 0.0, md.z)
	if d.length() < 0.1:
		return [0.0, 0.0]
	d = d.normalized()
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var along := d.dot(fwd)
	if along < -0.7:
		return [back, back]
	var err := wrapf(atan2(d.x, d.z) - yaw, -PI, PI)
	var base := clampf(along, 0.0, 1.0)
	var turn := clampf(err * turn_k, -1.0, 1.0)
	return [clampf(base + turn, -1.0, 1.0), clampf(base - turn, -1.0, 1.0)]


## Where the slot's rower may step out of `bid`: the jetty head when the boat lies at the mooring, else the nearest
## dry, walkable bank within land_reach_m of the hull. Vector3.INF: nowhere.
func landing_spot(bid: int) -> Vector3:
	var rb := rowboats()
	if rb == null or not rb.has_boat(bid):
		return Vector3.INF
	var p: Vector3 = rb.state_of_boat(bid)["pos"]
	if is_at_jetty(bid):
		return Vector3(JETTY_STEP.x, world.ground_y_at(JETTY_STEP.x, JETTY_STEP.y) + 0.02, JETTY_STEP.y)
	var reach := rf("row", "land_reach_m", 3.5)
	var best := Vector3.INF
	var best_d := INF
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
	return best


func disembark(slot: int) -> Dictionary:
	if not aboard.has(slot):
		return {"ok": false, "error": "not_aboard"}
	var bid := int(aboard[slot])
	var at := landing_spot(bid)
	if not at.is_finite():
		_toast(prompt("no_bank"))
		return {"ok": false, "error": "no_bank"}
	var rb := rowboats()
	var at_jetty := is_at_jetty(bid)
	rb.disembark_boat(bid, slot)
	if at_jetty:
		var st := rb.state_of_boat(bid)
		rb.place_boat(bid, Vector3(MOOR_AT.x, (st["pos"] as Vector3).y, MOOR_AT.y), MOOR_YAW)
		rb.moor_boat(bid, DOCK_ID, Vector3(MOOR_AT.x, (st["pos"] as Vector3).y, MOOR_AT.y))
	_release_rider(slot)
	aboard.erase(slot)
	var a := _actor(slot)
	if a != null:
		if world != null:
			world.teleport_player(a, at)
		else:
			a.global_position = at
	landings += 1
	landed.emit(slot, bid, at)
	return {"ok": true, "error": "", "at": at, "jetty": at_jetty}


func _physics_process(dt: float) -> void:
	if world == null or dt <= 0.0:
		return
	var rb := rowboats()
	if rb == null:
		return
	var wq := Callable(world, &"query_water_y")
	var turn_k := rf("row", "oar_turn", 0.9)
	var back := rf("row", "back_oar", -0.6)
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
	for slot_v: Variant in aboard.keys():
		var slot := int(slot_v)
		if rb.boat_of_slot(slot) != int(aboard[slot]):
			_release_rider(slot)
			aboard.erase(slot)
			_toast(prompt("sunk"))
	_accum += dt
	if _accum >= TICK_S:
		var step := _accum
		_accum = 0.0
		_tick_swim(_slot(), step)


## The words follow the body every frame, after it has moved (ValleyKeyGate.put_words).
func _process(_dt: float) -> void:
	if world != null and rowboats() != null:
		_sync_prompt()
	if _post_node is StandIns:                             # Wade turns to whoever stands before him, and back to his place
		var a := _actor(_slot())
		var by := wade_pos()
		var near := a != null and Vector2(a.global_position.x - by.x, a.global_position.z - by.z).length() < WADE_MINDS_M
		(_post_node as StandIns).turn("osric_wade", StandIns.yaw_to(by, a.global_position) if near else _inland())


const WADE_MINDS_M := 4.5


# ------------------------------------------------------------------ swimming rules

const REST_LOAD := 0.12        # SwimController.load_of: with more than this about him nobody rests on the water

## The valley's swimming rules for `slot` over `dt` seconds (see the class doc).
func _tick_swim(slot: int, dt: float) -> void:
	var sess := _session()
	var a := _actor(slot)
	if sess == null or sess.swim == null or a == null or not sess.swim.has_slot(slot):
		return
	# He who was had out of the water is set down where the land may still be being laid, and nobody steps his swim there: it stayed the
	# one he drowned in, and he choked on, on dry land, until he fell a second time (QA AUDIT_11).
	if _had_out.has(slot) and not a.is_down():
		_had_out.erase(slot)
		sess.swim.had_out(slot)
		a.in_water = false
		a.is_swimming = false
	if world != null and world.is_held(a) and sess.swim.fight_of(slot) <= 0.0 and bool(sess.swim.state_of(slot).get("head_under", false)):
		return                                           # (taken up again under water: he holds his breath until the water is there)
	var sst := sess.swim.state_of(slot)
	var swimming := bool(sst.get("swimming", false))
	if swimming and a.vitals != null:
		var kg := float(sst.get("armour_mass_kg", 0.0))
		var load := SwimController.load_of(kg)
		var goes := a.move_dir.length_squared() > 0.01
		var cost := (rf("swim", "stroke_cost", 3.0) if goes else rf("swim", "tread_cost", 0.6)) * (1.0 + rf("swim", "load_cost", 3.0) * load)
		if goes or load > REST_LOAD:                       # (who lies still and light on the water gets his wind back: RigActor.swim_rest)
			a.vitals.spend(cost * dt)
		a.swim_rest = 0.0 if goes or sess.swim.fight_of(slot) > 0.0 else rf("swim", "rest_regen", 0.15) * maxf(0.0, 1.0 - load / REST_LOAD)
		if kg >= rf("swim", "warn_load_kg", 3.0):
			_warn(slot, "load", prompt("load"))
		if sess.swim.fight_of(slot) <= 0.0:
			_fight_told.erase(slot)
		elif not _fight_told.has(slot):                    # one line for one fight, by what it began with
			_fight_told[slot] = true
			var air := float(sst.get("breath", 100.0)) <= 0.0 and a.vitals.stamina > 30.0      # held under with wind to spare: it is up he must
			_warn(slot, "choke" if air else "fight", prompt("choke" if air else "fight"))
		if a.vitals.stamina <= 30.0:
			_warn(slot, "tired", prompt("tired"))
	var breath := float(sst.get("breath", 100.0))
	var under := bool(sst.get("head_under", false))
	if slot == _slot():
		_edge(slot, swimming, under, breath, a, sess.swim.fight_of(slot))
	_cough_t[slot] = maxf(0.0, float(_cough_t.get(slot, 0.0)) - dt)
	var going := sess.swim.fight_of(slot) > 0.0          # (he goes under for good: that one line is enough)
	if under and not going and breath < rf("swim", "warn_breath", 35.0):
		_warn(slot, "breath", prompt("breath"))
	if under and not going and float(sst.get("armour_mass_kg", 0.0)) > SwimController.HEAVY_ARMOUR_KG:
		_warn(slot, "armour", prompt("armour"))
	if sess.swim.fight_of(slot) >= 1.0 and swimming and a.vitals != null and not a.is_down():
		_choke(slot, a, dt, a.vitals.max_hp / maxf(rf("swim", "gone_s", 3.0), 0.1))
	elif breath <= 0.0 and under and a.vitals != null and not a.is_down():
		_choke(slot, a, dt, rf("swim", "choke_hp_s", 14.0))
	elif not under and _gasp_lock.has(slot):
		_gasp_lock.erase(slot)
		if not a.is_down() and float(_cough_t.get(slot, 0.0)) <= 0.0:
			_cough_t[slot] = COUGH_S
			gasps += 1
			_warn(slot, "gasp", prompt("gasp"))
			gasped.emit(slot)


## No breath and the head under: the water takes his health until he is up; at none left it has beaten him. The fall is
## the actor's own (defeat.json's "environment": down, or dead in a permadeath journey); what comes of it is `rescue`.
func _choke(slot: int, a: RigActor, dt: float, hp_s: float) -> void:
	if not _gasp_lock.has(slot):
		_gasp_lock[slot] = true
	a.vitals.hp -= hp_s * dt
	if a.vitals.hp > 0.0:
		return
	drowned[slot] = a.global_position
	_gasp_lock.erase(slot)                             # (whoever is pulled out has coughed it up hours ago)
	a._fall({"attacker": null, "family": &"water", "kind": &"environment", "dtype": "crush", "zone": &"torso"}, Vector3.ZERO, 0)


## The plan for a defeat by the water (LivingValley._wake_from_defeat): what it costs him is what any other fall costs
## (`plan`: hours, health, wound, purse), told in the water's words, and he wakes on dry land; `plan` itself for any other defeat.
static func rescue(p_host: Node, plan: Dictionary) -> Dictionary:
	var w := p_host.get_node_or_null(NODE_NAME) as ValleyWater
	var slot := w._slot() if w != null else -1
	if w == null or not w.drowned.has(slot):
		return plan
	var at: Vector3 = w.drowned[slot]
	w.drowned.erase(slot)
	w._had_out[slot] = true
	var out := plan.duplicate()
	out["victor"] = &"water"
	var taken := int(out.get("coin_taken", 0))
	var how := StringName(out.get("outcome", &"rescued"))
	if how in [&"left", &"none"]:
		out["text"] = prompt("rescue_alone")
	elif taken > 0 or how == &"robbed":
		out["text"] = VoiceWords.fill(prompt("rescue_robbed"), {"paid": VoiceWords.money(taken)}) if taken > 0 else prompt("rescue_alone")
	elif w.post_pos.is_finite() and at.distance_to(w.post_pos) <= w.rf("swim", "rescue_reach_m", 160.0):
		out["text"] = prompt("rescue_wade")
		var s := w._session()
		if s != null:
			w.saved_row(slot)                                  # (a row from before the book by slot is put in its place first)
			var was: Variant = s.journey.get("wade_saved")
			var book: Dictionary = was if was is Dictionary else {}
			book[str(slot)] = {"day": w._day(), "thanked": false, "told": {}}             # his first word that day is for that, and there is a row to thank him (JSON, saved)
			s.journey["wade_saved"] = book
		out["wake_at"] = w.beside_wade()
		out["wake_toward"] = w.wade_pos()
	else:
		out["text"] = prompt("rescue_far")
	if String(out.get("wound_text", "")) != "":
		out["wound_text"] = prompt("rescue_wound")
	if not out.has("wake_at") and how != &"rescued":
		out["wake_at"] = w._bank_near(at)
	out["wake_wet"] = out.has("wake_at")
	return out


## The nearest dry ground to a place in the water, level enough to lie on; the post when there is none near.
func _bank_near(at: Vector3) -> Vector3:
	for r: float in [2.0, 4.0, 6.0, 9.0, 12.0, 16.0, 22.0, 30.0, 40.0, 60.0, 90.0]:
		for i in 24:
			var a := TAU * float(i) / 24.0
			var p := Vector3(at.x + cos(a) * r, 0.0, at.z + sin(a) * r)
			p.y = float(world.ground_y_at(p.x, p.z))
			if world.query_water_y(p) > p.y - 0.3 or world.query_water_y(p + Vector3(cos(a), 0.0, sin(a)) * 1.5) > p.y - 0.3:
				continue
			if absf(float(world.ground_y_at(p.x + 1.0, p.z)) - p.y) < 0.6 and absf(float(world.ground_y_at(p.x, p.z + 1.0)) - p.y) < 0.6:
				return p
	return post_pos if post_pos.is_finite() else at


## A line the first time in his journey (journey.water_told), and never again: from then on he knows what the sound of his
## breath and the dark at the edge of the picture mean.
func _warn(slot: int, kind: String, text: String) -> void:
	var s := _session()
	if s == null:
		return
	var told: Dictionary = s.journey.get("water_told", {})
	var k := "%d:%s" % [slot, kind]
	if told.has(k):
		return
	told[k] = true
	s.journey["water_told"] = told
	_toast(text)


## How far the dark has come in from the edge of the picture: a little as his wind runs out, much as his air does, and from
## the moment he goes under for good it closes until he is gone.
static func edge_of(swimming: bool, under: bool, breath: float, wind: float, fight: float) -> float:
	var k := 0.4 * smoothstep(0.35, 0.0, wind) if swimming else 0.0
	if under:
		k = maxf(k, 0.7 * smoothstep(50.0, 0.0, breath))
	return maxf(k, 0.55 + 0.45 * fight) if fight > 0.0 else k


func _edge(slot: int, swimming: bool, under: bool, breath: float, a: RigActor, fight: float) -> void:
	var h: Variant = host.get("hud") if host != null else null
	if h == null or not is_instance_valid(h) or not (h as Object).has_method(&"hold_edge"):
		return
	var wind := a.vitals.stamina / maxf(a.vitals.max_stamina, 1.0) if a.vitals != null else 1.0
	(h as Object).call(&"hold_edge", 1.0 if a.is_down() and drowned.has(slot) else edge_of(swimming, under, breath, wind, fight))


# ------------------------------------------------------------------ interact, prompts

## What the interact key reaches for `slot`: {"kind": "land" | "board" (with "boat") | "post", "distance_m"}, {}.
## Cloud Z: what this system would answer the interact key with, unless the valley's own pick is nearer (ValleyKeyGate).
func interact_target(slot: int) -> Dictionary:
	var t := _own_interact_target(slot)
	if not t.is_empty() and ValleyKeyGate.yields(host, float(t.get("distance_m", 0.0)), "boats", false,
			ValleyKeyGate.looks_at(host, t["at"], 1.4 if String(t["kind"]) != "post" else 0.3) if t.has("at") else -1):
		return {}
	return t


func _own_interact_target(slot: int) -> Dictionary:
	if aboard.has(slot):
		return {"kind": "land", "boat": aboard[slot], "distance_m": 0.0}
	var a := _actor(slot)
	if a == null or world == null:
		return {}
	var best := {}
	var best_d := INF
	for bid: int in boats_of(slot):
		var may := can_board(slot, bid)
		if bool(may["ok"]) or String(may["error"]) == "ice":
			var p: Vector3 = rowboats().state_of_boat(bid)["pos"]
			var d := Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length()
			if d < best_d:
				best_d = d
				best = {"kind": "board" if bool(may["ok"]) else "iced", "boat": bid, "distance_m": d, "at": p}
	if post_pos.is_finite() and not a.is_riding():
		var dp := Vector2(a.global_position.x - post_pos.x, a.global_position.z - post_pos.z).length()
		if _to_thank(slot):                                          # he stands before the man who had him out: that is who he speaks with
			dp = minf(dp, Vector2(a.global_position.x - wade_pos().x, a.global_position.z - wade_pos().z).length())
		if dp <= POST_REACH_M and absf(a.global_position.y - post_pos.y) < 2.5 and dp < best_d:
			best = {"kind": "post", "distance_m": dp, "at": post_pos}
	return best


## The interact key for `slot`; true when it was ours.
func try_interact(slot: int) -> bool:
	var t := interact_target(slot)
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
	return false


func _unhandled_input(event: InputEvent) -> void:
	if host == null or world == null or not is_inside_tree():
		return
	if not event.is_action_pressed(&"interact", false, true):
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	if bool(host.get("_in_dungeon")):
		return
	var slot := _slot()
	var vm := host.get_node_or_null(ValleyMounts.NODE_NAME) as ValleyMounts
	if vm != null and not aboard.has(slot) and (vm.is_mounted(slot) or not vm.interact_target(slot).is_empty()):
		return                           # the horse's key first
	if try_interact(slot):
		get_viewport().set_input_as_handled()


func prompt_for(slot: int) -> String:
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
	return ""


func _sync_prompt() -> void:
	var txt := prompt_for(_slot())
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _clear_prompt() -> void:
	if not _prompt_owned:
		return
	_prompt_owned = false
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"clear_prompt"):
		(h as Object).call(&"clear_prompt")


func _toast(text: String) -> void:
	if text == "":
		return
	last_toast = text
	toast_log.append(text)
	if toast_log.size() > 8:
		toast_log.pop_front()
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ saving

## The slot's hire record (ValleyWaterSave `hire`).
func capture_slot(slot: int) -> Dictionary:
	if not hires.has(slot):
		return {}
	var h: Dictionary = hires[slot]
	return {"boat_id": int(h["boat_id"]), "deposit_cp": int(h.get("deposit_cp", 0))}


## How he is, for the save: a load must not heal him (nor give him back the breath he drowns for: that is in the swim state).
func capture_body(slot: int) -> Dictionary:
	var a := _actor(slot)
	if a == null or a.vitals == null or a.is_down():
		return {}
	return {"hp_pm": clampi(roundi(a.vitals.hp / maxf(a.vitals.max_hp, 1.0) * 1000.0), 1, 1000),
		"wind_pm": clampi(roundi(a.vitals.stamina / maxf(a.vitals.max_stamina, 1.0) * 1000.0), 0, 1000),
		"wet_pm": clampi(roundi(a.rig.wetness * 1000.0), 0, 1000) if a.rig != null else 0}


func restore_body(slot: int, d: Dictionary) -> void:
	var a := _actor(slot)
	if a == null or a.vitals == null or d.is_empty():
		return
	a.vitals.hp = a.vitals.max_hp * float(d.get("hp_pm", 1000)) / 1000.0
	a.vitals.stamina = a.vitals.max_stamina * float(d.get("wind_pm", 1000)) / 1000.0
	if a.rig != null:
		a.rig.wetness = float(d.get("wet_pm", 0)) / 1000.0
		a.rig.soak(false, 0.0)


## Puts back what a load read for `slot`: the hire; and whoever was aboard is seated again (_sync_boats).
func apply_restored(slot: int, d: Dictionary) -> void:
	if aboard.has(slot):
		_release_rider(slot)
		aboard.erase(slot)
	hires.erase(slot)
	if not d.is_empty():
		hires[slot] = {"boat_id": int(d["boat_id"]), "deposit_cp": int(d.get("deposit_cp", 0))}
