class_name ValleyWeave
extends Node
## Lane N weave (docs/cloud/n/reach/weave.md): where the lane's parts answer each other and the living world.
##
##   HOME     once the player's homestead is finished (ValleyHomestead phase "home"), it is a home lot the residents'
##            routines can walk to (BelorgardPlaces.homes, a doorstep seat by its door); ValleyFamily reads this node
##            first for `resident_home_lot` / `house_ready` / `house_label`, so the spouse (and the children's home)
##            move from the Flagon to the house. The move is told once (toast and notice, the house named); the day
##            rides in the family sim's spouse record (`home_moved_day`), so it saves with the journey. The house's
##            door card greets the player with the spouse and children who live there; a child born there is noticed
##            as born in the house. While no homestead is finished, a house bought in town (ValleyHomes, cloud X) is
##            the family's home the same way: the hearth house, else the first owned, as long as its door opens; under
##            a repossession notice they go to the Flagon, and come back when the upkeep is paid (each told once).
##   REMARKS  residents out and about near the player say one line on the player's livelihoods: a catch, a harvest,
##            a hunt, a glut at the market (ValleyLand.worked), the player's shop (ValleyHomestead), a boat of the
##            player's own (ValleyWater) or war gear for the horse (ValleySaddle). Bounded: each kind at most once a day
##            per player, at most max_per_day a day, every_s seconds apart; spoken through the ambient bark gate as
##            ValleyHomestead's resident remarks are. Lines in data/ai/valley_weave.json.
##   NEEDS    with player.needs = full, the land's hard work (till, harvest, dig, hunt) counts as exertion for the
##            game minutes it took (ValleyNeeds.note_work), and so does rowing (ValleyNeeds.exertion_now ->
##            `rowing`). Eating your own catch, eggs or crop is the land's eat path (ValleyLand: eat, eat:<good>).
##
## One node under LivingValley (`of()`), built from ValleyEconomyBinding.after_world_ready. Keeps no save state of its
## own: the remark bounds are a day's (a load may let a resident say today's line again), the house and the family
## are their parts' saves. Per player slot; no raw RNG; no input.

const NODE_NAME := "ValleyWeave"
const DOC := "valley_weave"
const TICK_S := 0.5

var host: Node = null
var world: ValleyWorld = null
var remark_log: Array = []           # [{slot, day, kind, who, text, t}] every line said (bounded to 64)
var last_remark := ""
var last_toast := ""
var moved_in := 0
var work_noted := 0

var _fresh: Dictionary = {}          # slot -> {kind: day it happened}
var _said: Dictionary = {}           # slot -> {kind: day said}
var _cool: Dictionary = {}           # slot -> seconds before the next remark
var _t := 0.0                        # seconds this node has run (the log's clock)
var _accum := 0.0
var _land: ValleyLand = null


static func find(p_host: Node) -> ValleyWeave:
	var zzt := Time.get_ticks_usec()
	if p_host == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd find:50")
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd find:51")
	return n as ValleyWeave if n is ValleyWeave else null


static func of(p_host: Node) -> ValleyWeave:
	var zzt := Time.get_ticks_usec()
	var have := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd of:56")
	if have != null:
		return have
	zzt = LoadTrace.zz(zzt, "valley_weave.gd of:58")
	var nb := ValleyWeave.new()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd of:59")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_weave.gd of:60")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_weave.gd of:61")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd of:62")
	return nb


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return AiData.load_doc(DOC)


static func sec(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return doc().get(key, {}) as Dictionary


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, key)).format(args)


static func lines(kind: String) -> Array:
	var zzt := Time.get_ticks_usec()
	return (doc().get("remarks", {}) as Dictionary).get(kind, []) as Array


# ------------------------------------------------------------------ pure rules (the unit test reads these)

## The exertion of a drained span of `minutes`: `sampled` for the time the frames saw, and the hard work noted for up
## to all of it (`work_min` minutes summing `work_sum` exertion-minutes). Returns [exertion, work_min left, work_sum
## left]: work beyond this span waits for the next.
static func blend_exertion(sampled: float, minutes: float, work_min: float, work_sum: float) -> Array:
	var zzt := Time.get_ticks_usec()
	if minutes <= 0.0 or work_min <= 0.0:
		return [sampled, maxf(work_min, 0.0), maxf(work_sum, 0.0)]
	zzt = LoadTrace.zz(zzt, "valley_weave.gd blend_exertion:89")
	var used := minf(work_min, minutes)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd blend_exertion:90")
	var used_sum := work_sum * used / work_min
	zzt = LoadTrace.zz(zzt, "valley_weave.gd blend_exertion:91")
	var ex := (used_sum + sampled * (minutes - used)) / minutes
	zzt = LoadTrace.zz(zzt, "valley_weave.gd blend_exertion:92")
	return [ex, work_min - used, work_sum - used_sum]


## The kind a resident should remark on now, "" for none. `fresh`: {kind: day it happened}; `standing`: kinds the
## player has now; `said`: {kind: day said}. Each kind once a day; events stay fresh `fresh_days` after their day; at
## most `max_per_day` lines a day.
static func pick_kind(order: Array, fresh: Dictionary, standing: Array, said: Dictionary, day: int, fresh_days: int, max_per_day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var today := 0
	zzt = LoadTrace.zz(zzt, "valley_weave.gd pick_kind:100")
	for k: Variant in said.keys():
		if int(said[k]) == day:
			today += 1
	zzt = LoadTrace.zz(zzt, "valley_weave.gd pick_kind:103")
	if today >= max_per_day:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_weave.gd pick_kind:105")
	for k_v: Variant in order:
		var k := String(k_v)
		if said.has(k) and int(said[k]) == day:
			continue
		var due := standing.has(k)
		if not due and fresh.has(k):
			var d := int(fresh[k])
			due = d <= day and day - d <= fresh_days and (not said.has(k) or int(said[k]) < d)
		if due:
			return k
	zzt = LoadTrace.zz(zzt, "valley_weave.gd pick_kind:115")
	return ""


## The bounds every remark log must keep (empty when it does): a kind at most once a day per slot, at most
## `max_per_day` a day per slot, `every_s` seconds between a slot's lines.
static func check_log(log: Array, every_s: float, max_per_day: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var errs: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_weave.gd check_log:122")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "valley_weave.gd check_log:123")
	var per_day := {}
	zzt = LoadTrace.zz(zzt, "valley_weave.gd check_log:124")
	var last_t := {}
	zzt = LoadTrace.zz(zzt, "valley_weave.gd check_log:125")
	for e_v: Variant in log:
		var e := e_v as Dictionary
		var slot := int(e.get("slot", 0))
		var key := "%d:%d:%s" % [slot, int(e.get("day", 0)), String(e.get("kind", ""))]
		if seen.has(key):
			errs.append("twice in a day: " + key)
		seen[key] = true
		var dk := "%d:%d" % [slot, int(e.get("day", 0))]
		per_day[dk] = int(per_day.get(dk, 0)) + 1
		if int(per_day[dk]) > max_per_day:
			errs.append("over %d a day: %s" % [max_per_day, dk])
		if last_t.has(slot) and float(e.get("t", 0.0)) - float(last_t[slot]) < every_s - 0.001:
			errs.append("too soon after the last: %s at %.2f s" % [key, float(e.get("t", 0.0))])
		last_t[slot] = float(e.get("t", 0.0))
		if String(e.get("text", "")) == "":
			errs.append("an empty line: " + key)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd check_log:141")
	return errs


static func row_exertion() -> float:
	var zzt := Time.get_ticks_usec()
	return float(sec("work").get("row_exertion", 1.8))


## True while `slot`'s body is in the rower's seat of a boat and pulling (the movement action held).
static func rowing(p_host: Node, slot: int, a: RigActor) -> bool:
	var zzt := Time.get_ticks_usec()
	if p_host == null or a == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_weave.gd rowing:152")
	var vw := p_host.get_node_or_null("ValleyWater")
	zzt = LoadTrace.zz(zzt, "valley_weave.gd rowing:153")
	return vw is ValleyWater and (vw as ValleyWater).is_aboard(slot) and a.move_dir.length_squared() > 0.01


# ------------------------------------------------------------------ the valley's parts

func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _session:164")
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var zzt := Time.get_ticks_usec()
	if host == null or slot != _slot():
		return null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _actor:170")
	var a: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _actor:171")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func _residents() -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get("ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _residents:176")
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _residents:178")
	return null


func _homestead() -> ValleyHomestead:
	var zzt := Time.get_ticks_usec()
	var n := host.get_node_or_null(ValleyHomestead.NODE_NAME) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _homestead:183")
	return n as ValleyHomestead if n is ValleyHomestead else null


func _family() -> ValleyFamily:
	var zzt := Time.get_ticks_usec()
	var n := host.get_node_or_null(ValleyFamily.NODE_NAME) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _family:188")
	return n as ValleyFamily if n is ValleyFamily else null


func day() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd day:193")
	if s == null or s.chronicle == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_weave.gd day:195")
	return int(s.chronicle.call(&"get_tick")) / 1440


func build(p_world: ValleyWorld) -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd build:201")
	world = p_world
	zzt = LoadTrace.zz(zzt, "valley_weave.gd build:202")
	var land := host.get_node_or_null(ValleyLand.NODE_NAME) as ValleyLand if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd build:203")
	if land != _land and _land != null and is_instance_valid(_land) and _land.worked.is_connected(_on_land_worked):
		_land.worked.disconnect(_on_land_worked)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd build:205")
	_land = land
	zzt = LoadTrace.zz(zzt, "valley_weave.gd build:206")
	if _land != null and not _land.worked.is_connected(_on_land_worked):
		_land.worked.connect(_on_land_worked)


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	if _land != null and is_instance_valid(_land) and _land.worked.is_connected(_on_land_worked):
		_land.worked.disconnect(_on_land_worked)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _exit_tree:213")
	_land = null


# ------------------------------------------------------------------ the family in the house

func _homestead_ready(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _homestead_ready:220")
	return hs != null and hs.phase(slot) == "home"


func _town_homes() -> ValleyHomes:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _town_homes:225")
	return ValleyHomes.of(s) if s != null else null


## The house `slot` bought in town for the family to live in ({} = none): the hearth house, else the first owned;
## only one whose door opens to them (a repossession notice shuts it). A row of ValleyHomes.houses.
func _bought_home(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _town_homes()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _bought_home:232")
	if h == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _bought_home:234")
	var first := {}
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _bought_home:235")
	for bid: int in h.homes_of(slot):
		if not h.door_open_for(slot, bid):
			continue
		if bool(h.deed(bid).get("hearth_home", false)):
			return h.house_by_bid(bid)
		if first.is_empty():
			first = h.house_by_bid(bid)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _bought_home:242")
	return first


## True once `slot` has a house of their own for the family: the finished homestead, else a house bought in town
## (ValleyFamily reads this as its home lane's `house_ready`).
func house_ready(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _homestead_ready(slot) or not _bought_home(slot).is_empty()


## What the family calls the house: "your cottage", or a bought house by its name (ValleyFamily's toast reads it).
func house_label(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not _homestead_ready(slot):
		return String(_bought_home(slot).get("label", ""))
	zzt = LoadTrace.zz(zzt, "valley_weave.gd house_label:255")
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd house_label:256")
	var plan := String((hs.state.get(slot, {}) as Dictionary).get("plan", ""))
	zzt = LoadTrace.zz(zzt, "valley_weave.gd house_label:257")
	return word("house_label", {"plan": ValleyHomestead.word(plan).to_lower()})


func lot_id(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not _homestead_ready(slot):
		var bought := _bought_home(slot)
		if not bought.is_empty():
			return town_lot(String(bought["site"]))
	zzt = LoadTrace.zz(zzt, "valley_weave.gd lot_id:265")
	return _homestead_lot(slot)


static func _homestead_lot(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s%d" % [String(sec("home").get("lot_prefix", "homestead_")), slot]


## The home lot of a bought house, by its cottage's site id ("house_cottage_e").
static func town_lot(site: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(sec("home").get("town_lot_prefix", "house_")) + site


## The house as a home lot the residents can walk to ("" while there is none): its door, the way out of it and a
## doorstep seat, added to the residents' places (BelorgardPlaces.homes, as its own lots are).
func resident_home_lot(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:281")
	if not _homestead_ready(slot):
		var bought := _bought_home(slot)
		if bought.is_empty() or r == null or r.places == null:
			return ""
		var d3: Vector3 = bought["door"]
		var o3: Vector3 = bought["out"]
		return _add_lot(r, lot_id(slot), Vector2(d3.x, d3.z), Vector2(o3.x, o3.z), "town_seat_side_m")
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:288")
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:289")
	if not hs.here(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:291")
	var site: Dictionary = hs.sites.get(hs.site_of(slot), {})
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:292")
	if site.is_empty() or r == null or r.places == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:294")
	var door3: Vector3 = site["door"]
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:295")
	var z3: Vector3 = (site["xf"] as Transform3D).basis.z        # out of the house: its door need not be the wall's middle (V118)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:296")
	var door := Vector2(door3.x, door3.z)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:297")
	var out := Vector2(z3.x, z3.z).normalized()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:298")
	if out.length() < 0.5:
		out = Vector2(0, 1)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd resident_home_lot:300")
	return _add_lot(r, lot_id(slot), door, out)


func _add_lot(r: ValleyResidents, lot: String, door: Vector2, out: Vector2, seat_key := "seat_side_m") -> String:
	var zzt := Time.get_ticks_usec()
	if not r.places.homes.has(lot):
		var side := Vector2(-out.y, out.x)
		var seat := door + out * 0.25 + side * float(sec("home").get(seat_key, 1.5))
		r.places.homes[lot] = {"door": door + out * 0.7, "out": out, "seat": seat, "side": side}
		var sid := "home_seat_" + lot
		r.places.seats[sid] = {"id": sid, "zone": "homes:" + lot, "pos": seat, "yaw": atan2(out.x, out.y), "kind": "stool", "holder": ""}
		r.places.seat_order["homes:" + lot] = [sid] as Array[String]
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _add_lot:311")
	return lot


## The child's notice when the family lives in the house ("" otherwise: ValleyFamily's own words).
func child_notice(slot: int, child: String, player: String, spouse: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not house_ready(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_weave.gd child_notice:318")
	return word("child_home_notice", {"child": child, "player": player, "spouse": spouse, "house": house_label(slot)})


func _lives_home(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var vf := _family()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _lives_home:323")
	return vf != null and house_ready(slot) and vf.spouse_home(slot) == lot_id(slot)


## The door card's greeting: the spouse (and the children) who live in the house meet the player there.
static func door_greeting(p_host: Node, slot: int, spouse_word := "door_spouse") -> String:
	var zzt := Time.get_ticks_usec()
	var w := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd door_greeting:329")
	if w == null or not w._lives_home(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_weave.gd door_greeting:331")
	var st := w._family().state(slot)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd door_greeting:332")
	var out := word(spouse_word, {"spouse": String((st.get("spouse", {}) as Dictionary).get("name", ""))})
	zzt = LoadTrace.zz(zzt, "valley_weave.gd door_greeting:333")
	var kids: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_weave.gd door_greeting:334")
	for c_v: Variant in (st.get("children", []) as Array):
		kids.append(String((c_v as Dictionary).get("given_name", "")))
	zzt = LoadTrace.zz(zzt, "valley_weave.gd door_greeting:336")
	if not kids.is_empty():
		out += " " + word("door_children", {"children": " and ".join(kids)})
	zzt = LoadTrace.zz(zzt, "valley_weave.gd door_greeting:338")
	return out


## The bought house's door greeting: only at the door of the house the family lives in ("" at any other). The spouse
## keeps their own day, and in town the player may have passed them on the way: out, the door says so.
static func town_door_greeting(p_host: Node, slot: int, site: String) -> String:
	var zzt := Time.get_ticks_usec()
	var w := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd town_door_greeting:345")
	if w == null or w.lot_id(slot) != town_lot(site):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_weave.gd town_door_greeting:347")
	return door_greeting(p_host, slot, "door_spouse" if w._spouse_in(slot) else "door_spouse_out")


## True while the spouse is in the house they live in, or by its door.
func _spouse_in(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var vf := _family()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _spouse_in:353")
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _spouse_in:354")
	var ag := r.agent(String((vf.state(slot).get("spouse", {}) as Dictionary).get("key", ""))) if vf != null and r != null else null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _spouse_in:355")
	if ag == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _spouse_in:357")
	var door := r.places.home(String(ag.person.get("home", "")))["door"] as Vector2
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _spouse_in:358")
	return ag.phase == ValleyResidents.PH_INDOORS or Vector2(ag.pos.x, ag.pos.z).distance_to(door) <= float(sec("home").get("town_by_door_m", 4.0))


## Tells each of the family's moves once (toast, and the town's notice of a move in). In the spouse's record, so it
## saves with the journey: the day (`home_moved_day`), the lot last told (`home_told`; a record from before it was kept
## moved into the homestead) and the bought house a repossession shut on them (`home_shut`), until it opens again.
func _check_move_in(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var vf := _family()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:366")
	if vf == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:368")
	var live := vf._live_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:369")
	var sp: Dictionary = live.get("spouse", {})
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:370")
	if sp.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:372")
	var args := {"spouse": String(sp.get("name", "")), "player": String(live.get("full_name", ""))}
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:373")
	var told := String(sp.get("home_told", _homestead_lot(slot) if sp.has("home_moved_day") else ""))
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:374")
	var lives := vf.spouse_home(slot)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:375")
	if not house_ready(slot) or lives != lot_id(slot):
		var shut := _seized_home(slot, told)
		if not shut.is_empty() and lives != told:
			sp["home_shut"] = told
			sp["home_told"] = ""
			args["house"] = String(shut["label"])
			_toast(word("moved_out_toast", args))
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:383")
	if told == lives:
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:385")
	args["house"] = house_label(slot)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:386")
	sp["home_told"] = lives
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:387")
	var back := String(sp.get("home_shut", "")) == lives
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:388")
	sp.erase("home_shut")
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:389")
	if back:
		_toast(word("moved_back_toast", args))
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:392")
	sp["home_moved_day"] = day()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:393")
	moved_in += 1
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:394")
	_toast(word("moved_in_toast", args))
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _check_move_in:395")
	_notice(slot, "event.Household", word("moved_in_notice" if _homestead_ready(slot) else "moved_in_town_notice", args))


## The bought house of lot `lot` while a repossession notice shuts it on `slot` ({} otherwise).
func _seized_home(slot: int, lot: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _town_homes()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _seized_home:401")
	if h == null or lot == "":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _seized_home:403")
	for bid: int in h.homes_of(slot):
		var row := h.house_by_bid(bid)
		if h.is_seized(slot, bid) and town_lot(String(row["site"])) == lot:
			return row
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _seized_home:407")
	return {}


# ------------------------------------------------------------------ the land's work

func _on_land_worked(slot: int, choice_id: String, r: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not bool(r.get("ok", false)):
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _on_land_worked:415")
	var wk: Dictionary = (sec("work").get("kinds", {}) as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _on_land_worked:416")
	if wk.has(choice_id):
		var row: Array = wk[choice_id]
		var minutes := float(ValleyLand.cfg(String(row[0])).get(String(row[1]), 0))
		var needs := host.get_node_or_null(ValleyNeeds.NODE_NAME) as ValleyNeeds if host != null else null
		if needs != null and needs.active() and minutes > 0.0:
			needs.note_work(slot, float(sec("work").get("exertion", 2.0)), minutes)
			work_noted += 1
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _on_land_worked:423")
	if choice_id == "cast" and int(r.get("caught", 0)) > 0:
		note(slot, "catch")
	elif choice_id == "harvest":
		note(slot, "harvest")
	elif choice_id == "hunt" and int(r.get("qty", 0)) > 0:
		note(slot, "hunt")
	elif choice_id.begins_with("sell:") and _land != null:
		var good := StringName(choice_id.substr(5))
		if _land.glut_bp(good) >= int(ValleyLand.cfg("market").get("notice_at_bp", 1200)):
			note(slot, "glut")


## Something worth a remark happened to `slot` today.
func note(slot: int, kind: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not _fresh.has(slot):
		_fresh[slot] = {}
	zzt = LoadTrace.zz(zzt, "valley_weave.gd note:439")
	(_fresh[slot] as Dictionary)[kind] = day()


## The kinds `slot` has standing now: its shop, a boat of its own (bought, not hired), war gear for its horse.
func standing(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_weave.gd standing:445")
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd standing:446")
	if hs != null and not hs.business(slot).is_empty():
		out.append("shop")
	zzt = LoadTrace.zz(zzt, "valley_weave.gd standing:448")
	var vw := host.get_node_or_null("ValleyWater") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd standing:449")
	if vw is ValleyWater:
		var hired := int(((vw as ValleyWater).hires.get(slot, {}) as Dictionary).get("boat_id", 0))
		for bid: int in (vw as ValleyWater).boats_of(slot):
			if bid != hired:
				out.append("boat")
				break
	zzt = LoadTrace.zz(zzt, "valley_weave.gd standing:455")
	var vs := ValleySaddle.find(host)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd standing:456")
	if vs != null and not (vs.owned.get(slot, []) as Array).is_empty():
		out.append("gear")
	zzt = LoadTrace.zz(zzt, "valley_weave.gd standing:458")
	return out


func due_kind(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var rc := sec("remark")
	zzt = LoadTrace.zz(zzt, "valley_weave.gd due_kind:463")
	return pick_kind(rc.get("order", []) as Array, _fresh.get(slot, {}) as Dictionary, standing(slot), _said.get(slot, {}) as Dictionary,
		day(), int(rc.get("fresh_days", 1)), int(rc.get("max_per_day", 6)))


func _try_remark(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if float(_cool.get(slot, 0.0)) > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:470")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:471")
	var res := _residents()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:472")
	if a == null or res == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:474")
	var kind := due_kind(slot)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:475")
	if kind == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:477")
	var rc := sec("remark")
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:478")
	var p := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:479")
	var best: ValleyResidents.Agent = null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:480")
	var best_d := float(rc.get("reach_m", 6.0))
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:481")
	for ag: ValleyResidents.Agent in res.agents:
		if ag.phase != ValleyResidents.PH_AT and ag.phase != ValleyResidents.PH_WALK:
			continue
		var d := Vector2(ag.pos.x - p.x, ag.pos.z - p.z).length()
		if d <= best_d:
			best_d = d
			best = ag
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:488")
	if best == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:490")
	var ls := lines(kind)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:491")
	if ls.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:493")
	var text := String(ls[posmod(best.eid + remark_log.size(), ls.size())])
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:494")
	if not _said.has(slot):
		_said[slot] = {}
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:496")
	(_said[slot] as Dictionary)[kind] = day()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:497")
	_cool[slot] = float(rc.get("every_s", 20.0))
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:498")
	remark_log.append({"slot": slot, "day": day(), "kind": kind, "who": best.speaker, "text": text, "t": _t})
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:499")
	if remark_log.size() > 64:
		remark_log.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:501")
	last_remark = "%s: %s" % [best.speaker, text]
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _try_remark:502")
	if res.gate != null:
		res.gate.say(best.speaker, text, {"speaker_pos": best.pos, "listener_pos": p, "listener_forward": -a.global_transform.basis.z,
			"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": best.rig if (best.drawn and best.rig != null) else null,
			"head_height": best.rig.height if best.rig != null else 1.7})


# ------------------------------------------------------------------ the tick

func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if world == null or host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _physics_process:513")
	_t += dt
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _physics_process:514")
	for k: Variant in _cool.keys():
		_cool[k] = maxf(0.0, float(_cool[k]) - dt)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _physics_process:516")
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _physics_process:517")
	if _accum < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _physics_process:519")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _physics_process:520")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _physics_process:521")
	resident_home_lot(slot)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _physics_process:522")
	_check_move_in(slot)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _physics_process:523")
	_try_remark(slot)


func _notice(slot: int, key: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _notice:528")
	if s == null or s.notice_feed == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _notice:530")
	if not s.notice_feed.has_slot(slot):
		s.notice_feed.register_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _notice:532")
	s.notice_feed.push_notice(slot, key, {"text": text, "settlement_id": s.active_settlement_id,
		"tick": int(s.chronicle.call(&"get_tick")) if s.chronicle != null else 0, "importance": 0.6, "player_caused": true})


func _toast(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _toast:539")
	last_toast = line
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _toast:540")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_weave.gd _toast:541")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)
