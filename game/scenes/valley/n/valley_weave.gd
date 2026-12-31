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
	if p_host == null:
		return null
	var n := p_host.get_node_or_null(NODE_NAME)
	return n as ValleyWeave if n is ValleyWeave else null


static func of(p_host: Node) -> ValleyWeave:
	var have := find(p_host)
	if have != null:
		return have
	var nb := ValleyWeave.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func doc() -> Dictionary:
	return AiData.load_doc(DOC)


static func sec(key: String) -> Dictionary:
	return doc().get(key, {}) as Dictionary


static func word(key: String, args: Dictionary = {}) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, key)).format(args)


static func lines(kind: String) -> Array:
	return (doc().get("remarks", {}) as Dictionary).get(kind, []) as Array


# ------------------------------------------------------------------ pure rules (the unit test reads these)

## The exertion of a drained span of `minutes`: `sampled` for the time the frames saw, and the hard work noted for up
## to all of it (`work_min` minutes summing `work_sum` exertion-minutes). Returns [exertion, work_min left, work_sum
## left]: work beyond this span waits for the next.
static func blend_exertion(sampled: float, minutes: float, work_min: float, work_sum: float) -> Array:
	if minutes <= 0.0 or work_min <= 0.0:
		return [sampled, maxf(work_min, 0.0), maxf(work_sum, 0.0)]
	var used := minf(work_min, minutes)
	var used_sum := work_sum * used / work_min
	var ex := (used_sum + sampled * (minutes - used)) / minutes
	return [ex, work_min - used, work_sum - used_sum]


## The kind a resident should remark on now, "" for none. `fresh`: {kind: day it happened}; `standing`: kinds the
## player has now; `said`: {kind: day said}. Each kind once a day; events stay fresh `fresh_days` after their day; at
## most `max_per_day` lines a day.
static func pick_kind(order: Array, fresh: Dictionary, standing: Array, said: Dictionary, day: int, fresh_days: int, max_per_day: int) -> String:
	var today := 0
	for k: Variant in said.keys():
		if int(said[k]) == day:
			today += 1
	if today >= max_per_day:
		return ""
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
	return ""


## The bounds every remark log must keep (empty when it does): a kind at most once a day per slot, at most
## `max_per_day` a day per slot, `every_s` seconds between a slot's lines.
static func check_log(log: Array, every_s: float, max_per_day: int) -> Array[String]:
	var errs: Array[String] = []
	var seen := {}
	var per_day := {}
	var last_t := {}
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
	return errs


static func row_exertion() -> float:
	return float(sec("work").get("row_exertion", 1.8))


## True while `slot`'s body is in the rower's seat of a boat and pulling (the movement action held).
static func rowing(p_host: Node, slot: int, a: RigActor) -> bool:
	if p_host == null or a == null:
		return false
	var vw := p_host.get_node_or_null("ValleyWater")
	return vw is ValleyWater and (vw as ValleyWater).is_aboard(slot) and a.move_dir.length_squared() > 0.01


# ------------------------------------------------------------------ the valley's parts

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


func _residents() -> ValleyResidents:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	return null


func _homestead() -> ValleyHomestead:
	var n := host.get_node_or_null(ValleyHomestead.NODE_NAME) if host != null else null
	return n as ValleyHomestead if n is ValleyHomestead else null


func _family() -> ValleyFamily:
	var n := host.get_node_or_null(ValleyFamily.NODE_NAME) if host != null else null
	return n as ValleyFamily if n is ValleyFamily else null


func day() -> int:
	var s := _session()
	if s == null or s.chronicle == null:
		return 0
	return int(s.chronicle.call(&"get_tick")) / 1440


func build(p_world: ValleyWorld) -> void:
	if p_world == null:
		return
	world = p_world
	var land := host.get_node_or_null(ValleyLand.NODE_NAME) as ValleyLand if host != null else null
	if land != _land and _land != null and is_instance_valid(_land) and _land.worked.is_connected(_on_land_worked):
		_land.worked.disconnect(_on_land_worked)
	_land = land
	if _land != null and not _land.worked.is_connected(_on_land_worked):
		_land.worked.connect(_on_land_worked)


func _exit_tree() -> void:
	if _land != null and is_instance_valid(_land) and _land.worked.is_connected(_on_land_worked):
		_land.worked.disconnect(_on_land_worked)
	_land = null


# ------------------------------------------------------------------ the family in the house

func _homestead_ready(slot: int) -> bool:
	var hs := _homestead()
	return hs != null and hs.phase(slot) == "home"


func _town_homes() -> ValleyHomes:
	var s := _session()
	return ValleyHomes.of(s) if s != null else null


## The house `slot` bought in town for the family to live in ({} = none): the hearth house, else the first owned;
## only one whose door opens to them (a repossession notice shuts it). A row of ValleyHomes.houses.
func bought_home(slot: int) -> Dictionary:
	return _bought_home(slot)


func _bought_home(slot: int) -> Dictionary:
	var h := _town_homes()
	if h == null:
		return {}
	var first := {}
	var vf := _family()
	var sp: Dictionary = vf.state(slot).get("spouse", {}) if vf != null else {}
	for bid: int in h.homes_of(slot):
		if not h.door_open_for(slot, bid):
			continue
		if not sp.is_empty() and int(h.house_by_bid(bid).get("sid", 0)) != int(sp.get("town", 0)):
			continue                               # a family lives where husband or wife has their work: a house in another town is none for them
		if bool(h.deed(bid).get("hearth_home", false)):
			return h.house_by_bid(bid)
		if first.is_empty():
			first = h.house_by_bid(bid)
	return first


## True once `slot` has a house of their own for the family: the finished homestead, else a house bought in town
## (ValleyFamily reads this as its home lane's `house_ready`).
func house_ready(slot: int) -> bool:
	return _homestead_ready(slot) or not _bought_home(slot).is_empty()


## What the family calls the house: "your cottage", or a bought house by its name (ValleyFamily's toast reads it).
func house_label(slot: int) -> String:
	if not _homestead_ready(slot) or (_family() != null and not _family().country_house(slot).is_empty()):
		return String(_bought_home(slot).get("label", ""))
	var hs := _homestead()
	var plan := String((hs.state.get(slot, {}) as Dictionary).get("plan", ""))
	return word("house_label", {"plan": ValleyHomestead.word(plan).to_lower()})


func lot_id(slot: int) -> String:
	var away := _family().country_house(slot) if _family() != null else {}
	if not away.is_empty():                        # wed in a country town, and living there
		return town_lot(String(away["site"]))
	if not _homestead_ready(slot):
		var bought := _bought_home(slot)
		if not bought.is_empty():
			return town_lot(String(bought["site"]))
	return _homestead_lot(slot)


static func _homestead_lot(slot: int) -> String:
	return "%s%d" % [String(sec("home").get("lot_prefix", "homestead_")), slot]


## The home lot of a bought house, by its cottage's site id ("house_cottage_e").
static func town_lot(site: String) -> String:
	return String(sec("home").get("town_lot_prefix", "house_")) + site


## The house as a home lot the residents can walk to ("" while there is none): its door, the way out of it and a
## doorstep seat, added to the residents' places (BelorgardPlaces.homes, as its own lots are).
func resident_home_lot(slot: int) -> String:
	var r := _residents()
	if not _homestead_ready(slot):
		var bought := _bought_home(slot)
		if bought.is_empty() or r == null or r.places == null:
			return ""
		var d3: Vector3 = bought["door"]
		var o3: Vector3 = bought["out"]
		return _add_lot(r, lot_id(slot), Vector2(d3.x, d3.z), Vector2(o3.x, o3.z), "town_seat_side_m")
	var hs := _homestead()
	if not hs.here(slot):
		return ""
	var site: Dictionary = hs.sites.get(hs.site_of(slot), {})
	if site.is_empty() or r == null or r.places == null:
		return ""
	var door3: Vector3 = site["door"]
	var z3: Vector3 = (site["xf"] as Transform3D).basis.z        # out of the house: its door need not be the wall's middle (V118)
	var door := Vector2(door3.x, door3.z)
	var out := Vector2(z3.x, z3.z).normalized()
	if out.length() < 0.5:
		out = Vector2(0, 1)
	return _add_lot(r, lot_id(slot), door, out)


func _add_lot(r: ValleyResidents, lot: String, door: Vector2, out: Vector2, seat_key := "seat_side_m") -> String:
	if not r.places.homes.has(lot):
		var side := Vector2(-out.y, out.x)
		var seat := door + out * 0.25 + side * float(sec("home").get(seat_key, 1.5))
		r.places.homes[lot] = {"door": door + out * 0.7, "out": out, "seat": seat, "side": side}
		var sid := "home_seat_" + lot
		r.places.seats[sid] = {"id": sid, "zone": "homes:" + lot, "pos": seat, "yaw": atan2(out.x, out.y), "kind": "stool", "holder": ""}
		r.places.seat_order["homes:" + lot] = [sid] as Array[String]
	return lot


## The child's notice when the family lives in the house ("" otherwise: ValleyFamily's own words).
func child_notice(slot: int, child: String, player: String, spouse: String) -> String:
	if not house_ready(slot):
		return ""
	return word("child_home_notice", {"child": child, "player": player, "spouse": spouse, "house": house_label(slot)})


func _lives_home(slot: int) -> bool:
	var vf := _family()
	return vf != null and house_ready(slot) and vf.spouse_home(slot) == lot_id(slot)


## The door card's greeting: the spouse (and the children) who live in the house meet the player there.
static func door_greeting(p_host: Node, slot: int, spouse_word := "door_spouse") -> String:
	var w := find(p_host)
	if w == null or not w._lives_home(slot):
		return ""
	var st := w._family().state(slot)
	var out := word(spouse_word, {"spouse": String((st.get("spouse", {}) as Dictionary).get("name", ""))})
	var kids: Array[String] = []
	for c_v: Variant in (st.get("children", []) as Array):
		kids.append(String((c_v as Dictionary).get("given_name", "")))
	if not kids.is_empty():
		out += " " + word("door_child" if kids.size() == 1 else "door_children", {"children": " and ".join(kids)})
	return out


## The bought house's door greeting: only at the door of the house the family lives in ("" at any other). The spouse
## keeps their own day, and in town the player may have passed them on the way: out, the door says so.
static func town_door_greeting(p_host: Node, slot: int, site: String) -> String:
	var w := find(p_host)
	if w == null or w.lot_id(slot) != town_lot(site):
		return ""
	return door_greeting(p_host, slot, "door_spouse" if w._spouse_in(slot) else "door_spouse_out")


## True while the spouse is in the house they live in, or by its door.
func _spouse_in(slot: int) -> bool:
	var vf := _family()
	var away := vf.country_house(slot) if vf != null else {}
	if not away.is_empty():
		var at := SettlementTalk.crowd_of(host).whereabouts(int(away["sid"]), vf.spouse_key(slot))
		return bool(at.get("indoors", false)) and not bool(at.get("walking", false)) and String(at.get("building", "")) == String(away["building"])
	var r := _residents()
	var ag := r.agent(String((vf.state(slot).get("spouse", {}) as Dictionary).get("key", ""))) if vf != null and r != null else null
	if ag == null:
		return false
	var door := r.places.home(String(ag.person.get("home", "")))["door"] as Vector2
	return ag.phase == ValleyResidents.PH_INDOORS or Vector2(ag.pos.x, ag.pos.z).distance_to(door) <= float(sec("home").get("town_by_door_m", 4.0))


## Tells each of the family's moves once (toast, and the town's notice of a move in). In the spouse's record, so it
## saves with the journey: the day (`home_moved_day`), the lot last told (`home_told`; a record from before it was kept
## moved into the homestead) and the bought house a repossession shut on them (`home_shut`), until it opens again.
func _check_move_in(slot: int) -> void:
	var vf := _family()
	if vf == null:
		return
	var live := vf._live_state(slot)
	var sp: Dictionary = live.get("spouse", {})
	if sp.is_empty():
		return
	var args := {"spouse": String(sp.get("name", "")), "player": String(live.get("full_name", ""))}
	var told := String(sp.get("home_told", _homestead_lot(slot) if sp.has("home_moved_day") else ""))
	var lives := vf.spouse_home(slot)
	if not house_ready(slot) or lives != lot_id(slot):
		var shut := _seized_home(slot, told)
		if not shut.is_empty() and lives != told:
			sp["home_shut"] = told
			sp["home_told"] = ""
			args["house"] = String(shut["label"])
			_toast(word("moved_out_country_toast" if shut.has("sid") else "moved_out_toast", args))
		return
	if told == lives:
		return
	args["house"] = house_label(slot)
	sp["home_told"] = lives
	var back := String(sp.get("home_shut", "")) == lives
	sp.erase("home_shut")
	if back:
		_toast(word("moved_back_toast", args))
		return
	sp["home_moved_day"] = day()
	moved_in += 1
	_toast(word("moved_in_toast", args))
	args["town"] = String(_bought_home(slot).get("town", ""))
	_notice(slot, "event.Household", word("moved_in_country_notice" if String(args["town"]) != "" else ("moved_in_notice" if _homestead_ready(slot) else "moved_in_town_notice"), args))


## The bought house of lot `lot` while a repossession notice shuts it on `slot` ({} otherwise).
func _seized_home(slot: int, lot: String) -> Dictionary:
	var h := _town_homes()
	if h == null or lot == "":
		return {}
	for bid: int in h.homes_of(slot):
		var row := h.house_by_bid(bid)
		if h.is_seized(slot, bid) and town_lot(String(row["site"])) == lot:
			return row
	return {}


# ------------------------------------------------------------------ the land's work

func _on_land_worked(slot: int, choice_id: String, r: Dictionary) -> void:
	if not bool(r.get("ok", false)):
		return
	var wk: Dictionary = (sec("work").get("kinds", {}) as Dictionary)
	if wk.has(choice_id):
		var row: Array = wk[choice_id]
		var minutes := float(ValleyLand.cfg(String(row[0])).get(String(row[1]), 0))
		var needs := host.get_node_or_null(ValleyNeeds.NODE_NAME) as ValleyNeeds if host != null else null
		if needs != null and needs.active() and minutes > 0.0:
			needs.note_work(slot, float(sec("work").get("exertion", 2.0)), minutes)
			work_noted += 1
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
	if not _fresh.has(slot):
		_fresh[slot] = {}
	(_fresh[slot] as Dictionary)[kind] = day()


## The kinds `slot` has standing now: its shop, a boat of its own (bought, not hired), war gear for its horse.
func standing(slot: int) -> Array:
	var out: Array = []
	var hs := _homestead()
	if hs != null and not hs.business(slot).is_empty():
		out.append("shop")
	var vw := host.get_node_or_null("ValleyWater") if host != null else null
	if vw is ValleyWater:
		var hired := int(((vw as ValleyWater).hires.get(slot, {}) as Dictionary).get("boat_id", 0))
		for bid: int in (vw as ValleyWater).boats_of(slot):
			if bid != hired:
				out.append("boat")
				break
	var vs := ValleySaddle.find(host)
	if vs != null and not (vs.owned.get(slot, []) as Array).is_empty():
		out.append("gear")
	return out


func due_kind(slot: int) -> String:
	var rc := sec("remark")
	return pick_kind(rc.get("order", []) as Array, _fresh.get(slot, {}) as Dictionary, standing(slot), _said.get(slot, {}) as Dictionary,
		day(), int(rc.get("fresh_days", 1)), int(rc.get("max_per_day", 6)))


func _try_remark(slot: int) -> void:
	if float(_cool.get(slot, 0.0)) > 0.0:
		return
	var a := _actor(slot)
	var res := _residents()
	if a == null or res == null:
		return
	var kind := due_kind(slot)
	if kind == "":
		return
	var rc := sec("remark")
	var p := a.global_position
	var best: ValleyResidents.Agent = null
	var best_d := float(rc.get("reach_m", 6.0))
	for ag: ValleyResidents.Agent in res.agents:
		if ag.phase != ValleyResidents.PH_AT and ag.phase != ValleyResidents.PH_WALK:
			continue
		var d := Vector2(ag.pos.x - p.x, ag.pos.z - p.z).length()
		if d <= best_d:
			best_d = d
			best = ag
	if best == null:
		return
	var ls := lines(kind)
	if ls.is_empty():
		return
	var text := String(ls[posmod(best.eid + remark_log.size(), ls.size())])
	if not _said.has(slot):
		_said[slot] = {}
	(_said[slot] as Dictionary)[kind] = day()
	_cool[slot] = float(rc.get("every_s", 20.0))
	remark_log.append({"slot": slot, "day": day(), "kind": kind, "who": best.speaker, "text": text, "t": _t})
	if remark_log.size() > 64:
		remark_log.pop_front()
	last_remark = "%s: %s" % [best.speaker, text]
	if res.gate != null:
		res.gate.say(best.speaker, text, {"speaker_pos": best.pos, "listener_pos": p, "listener_forward": -a.global_transform.basis.z,
			"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": best.rig if (best.drawn and best.rig != null) else null,
			"head_height": best.rig.height if best.rig != null else 1.7})


# ------------------------------------------------------------------ the tick

func _physics_process(dt: float) -> void:
	if world == null or host == null:
		return
	_t += dt
	for k: Variant in _cool.keys():
		_cool[k] = maxf(0.0, float(_cool[k]) - dt)
	_accum += dt
	if _accum < TICK_S:
		return
	_accum = 0.0
	var slot := _slot()
	resident_home_lot(slot)
	_check_move_in(slot)
	_try_remark(slot)


func _notice(slot: int, key: String, text: String) -> void:
	var s := _session()
	if s == null or s.notice_feed == null:
		return
	if not s.notice_feed.has_slot(slot):
		s.notice_feed.register_slot(slot)
	s.notice_feed.push_notice(slot, key, {"text": text, "settlement_id": s.active_settlement_id,
		"tick": int(s.chronicle.call(&"get_tick")) if s.chronicle != null else 0, "importance": 0.6, "player_caused": true})


func _toast(line: String) -> void:
	if line == "":
		return
	last_toast = line
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)
