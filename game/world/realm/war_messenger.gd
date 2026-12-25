class_name WarMessenger
extends Node
## The people who bring the war to the lord (cloud U, the lead's slice plan 2026-12-22 and 2026-12-23): news and questions come
## from somebody who walks into the town, not from a card that opens by itself. Who they are is ROLES:
##   word     the host's RUNNER: a battle the ruler was not in. He has his own card (bread and a tip, or the road back).
##   brought  the enemy's HERALD: war is declared on the ruler. His words open the campaign's own card.
##   terms    the enemy's ENVOY under a white branch: the peace after a battle.
##   call     a league partner's RIDER: he waits to be answered. "Let the rider wait" sends him to stand by the inn, where he
##            can be spoken to again; a day later he comes and asks once more.
## Each of them:
##   COMING   a body on the road in (the wayfarers' stone side, SPAWN_M from the player and not in view), round the houses
##            (TownNav) to wherever the lord is; he follows a lord who walks on, and waits outside a door.
##   HERE     the interact key within REACH_M hears him: the card.
##   LEAVING  answered: he walks back until out of sight.
##   WAITING  the rider by the inn (`to_post` on his way there).
## ONE AT A TIME  only one of them walks; the next sets out when the last is gone, the most urgent first (`rank`). A rider who
##            stands by the inn is not in anybody's way.
## LATE       nobody came to hear him within LATE_MIN of the valley's time, or the hour of the matter is near (`margin` before
##            its `until`): the card opens by itself as it always did; the runner leaves his word at the board.
## A SIEGE    nobody comes in through a ringed town but the besieger's own envoy: the card opens by itself, and the runner's
##            word comes over the wall.
## Nothing here changes the war.
## SAVE       nobody's body is saved. The runner's word (`word`), the cards asked (`cards`, with the hour their bringer set out)
##            and the call that waits (`told` call_wait) are in WarCampaignLog: after a load they set out again, and the rider
##            who was let wait stands by the inn.
## MULTIPLAYER_READY: one errand of a kind a slot; the bodies are the local slot's. No draws.

const NODE_NAME := "WarMessenger"
const SPAWN_M := 46.0
const RUN_MPS := 3.3
const WALK_MPS := 1.4
const STOP_M := 1.9
const REACH_M := 3.0
const LATE_MIN := 180
const REPATH_S := 1.5
const TIP_CP := 10
const LOOK_S := 0.5                 # how often the errands are looked over
const GONE_M := 25.0                # the next may set out when the last is this far and out of sight
const STUCK_S := 150.0              # on his way out, or to the inn, for longer than this: he is there

## kind -> who brings it. `words`: his keys in war_words.json; `rank`: the lower goes first; `margin`: minutes before the
## matter's last hour at which the card opens by itself; `role`, `prop`: his body, from what the road's people have.
const ROLES := {
	"brought": {"words": "brought", "rank": 0, "margin": 60, "mps": 2.0, "role": "guard", "prop": "staff"},
	"word": {"words": "messenger", "rank": 1, "margin": 0, "mps": RUN_MPS, "role": "guard", "prop": ""},
	"terms": {"words": "terms", "rank": 2, "margin": 0, "mps": 2.0, "role": "merchant", "prop": "staff"},
	"call": {"words": "call", "rank": 3, "margin": 720, "mps": RUN_MPS, "role": "guard", "prop": ""},
	"embassy": {"words": "embassy", "rank": 4, "margin": 720, "mps": WALK_MPS, "role": "merchant", "prop": "staff"},
}


class Person extends RefCounted:
	var kind := ""
	var key := ""
	var state := ""                 # coming | here | leaving | to_post | waiting
	var pos := Vector3.ZERO
	var yaw := 0.0
	var id := 0
	var t := 0.0                    # seconds in this state
	var path: PackedVector2Array = PackedVector2Array()
	var path_t := 0.0

	func turn_to(s: String) -> void:
		if state != s:
			state = s
			t = 0.0
			path_t = 0.0

static var planted_two := false     # tests only (test_valley_matters VM16): nobody waits for the other, as before

var campaign: ValleyWarCampaign = null
var people: Array[Person] = []
var last_prompt := ""
## The one who walks, as others read him: "" when nobody does.
var state: String:
	get:
		var p := walker()
		return p.state if p != null else ""
var pos: Vector3:
	get:
		var p := walker()
		return p.pos if p != null else Vector3.ZERO
var _look_t := 0.0
var _looked := -1                   # the Chronicle's minute then: an hour slept through is answered at once
var _town := 0                      # the settlement the bodies stand in
var _issued := 0                    # the last decree's answer when last looked at
var _view: RoadLifeView = null
var _card: InteractionCardPresenter = null
var _prompt_owned := false
var _ids := 0


static func make(c: ValleyWarCampaign) -> WarMessenger:
	var zzt := Time.get_ticks_usec()
	var m := WarMessenger.new()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd make:95")
	m.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "war_messenger.gd make:96")
	m.campaign = c
	zzt = LoadTrace.zz(zzt, "war_messenger.gd make:97")
	c.add_child(m)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd make:98")
	return m


# ------------------------------------------------------------------ the rules (pure: tests call them)

## The most urgent of `errands` [{kind, ...}]: its index, -1 for none. Of two of a kind the first asked goes first.
static func first(errands: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var best := -1
	zzt = LoadTrace.zz(zzt, "war_messenger.gd first:106")
	for i in errands.size():
		if best < 0 or int(ROLES[errands[i].kind].rank) < int(ROLES[errands[best].kind].rank):
			best = i
	zzt = LoadTrace.zz(zzt, "war_messenger.gd first:109")
	return best


## Whether errand `q` {kind, since: when he set out (0: not yet), until: its last hour (0: none)} no longer waits to be heard.
static func is_late(q: Dictionary, now: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var since := int(q.get("since", 0))
	zzt = LoadTrace.zz(zzt, "war_messenger.gd is_late:115")
	var until := int(q.get("until", 0))
	zzt = LoadTrace.zz(zzt, "war_messenger.gd is_late:116")
	return (since > 0 and now - since >= LATE_MIN) or (until > 0 and now >= until - int(ROLES[q.kind].margin))


## Whether the bringer of `kind`, sent by realm `from`, gets into a town ringed by realm `ring` (0: open roads).
static func let_in(kind: String, from: int, ring: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return ring == 0 or (kind == "terms" and from == ring)


# ------------------------------------------------------------------ who walks

func _host() -> Node:
	var zzt := Time.get_ticks_usec()
	return campaign.host


func _word(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return campaign.slot_state(slot).get("word", {})


func _leader() -> Node3D:
	var zzt := Time.get_ticks_usec()
	var a: Variant = _host().get(&"player_actor") if _host() != null else null
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _leader:136")
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


func walker() -> Person:
	var zzt := Time.get_ticks_usec()
	for p: Person in people:
		if p.state != "waiting":
			return p
	zzt = LoadTrace.zz(zzt, "war_messenger.gd walker:143")
	return null


func _person(kind: String, key: String) -> Person:
	var zzt := Time.get_ticks_usec()
	for p: Person in people:
		if p.kind == kind and p.key == key and p.state != "leaving":
			return p
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _person:150")
	return null


## True while somebody brings this card, or will: it does not open by itself.
func brings(q: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return ROLES.has(String(q.kind)) and not bool(q.get("by_card", false))


## A word from the war is waiting or being told: nobody of the town runs up to him then (ValleyMatters). One messenger at a
## time, and the war's goes first; a runner of the town who is on his way already finishes, and the host's man waits for him. So it is
## with one of the realm's plotters (PlotLife).
static func afoot(p_host: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if planted_two:
		return false
	zzt = LoadTrace.zz(zzt, "war_messenger.gd afoot:164")
	if PlotLife.afoot(p_host):
		return true
	zzt = LoadTrace.zz(zzt, "war_messenger.gd afoot:166")
	var n := p_host.get_node_or_null(ValleyWarCampaign.NODE_NAME) as ValleyWarCampaign
	zzt = LoadTrace.zz(zzt, "war_messenger.gd afoot:167")
	if n == null:
		return false
	zzt = LoadTrace.zz(zzt, "war_messenger.gd afoot:169")
	return not (n.slot_state(slot).get("word", {}) as Dictionary).is_empty() or (n.messenger != null and (n.messenger.is_card_open() or n.messenger.state in ["coming", "here"]))


func send(slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	campaign.slot_state(slot)["word"] = {"text": text, "since": campaign._now()}


## The bodies are gone (a load, another town): whoever still has an errand sets out again.
func reset() -> void:
	var zzt := Time.get_ticks_usec()
	people.clear()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd reset:179")
	_look_t = 0.0
	zzt = LoadTrace.zz(zzt, "war_messenger.gd reset:180")
	if _view != null and is_instance_valid(_view):
		_view.queue_free()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd reset:182")
	_view = null


## The realm whose host rings this town, 0 when the roads are open (or the ring is the ruler's own).
func ring() -> int:
	var zzt := Time.get_ticks_usec()
	var vs := _siege()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd ring:188")
	if vs == null or not vs.is_besieged() or vs.command.side(campaign.local_slot()) == "host":
		return 0
	zzt = LoadTrace.zz(zzt, "war_messenger.gd ring:190")
	return int(vs.state().siege.get("besieger_realm", 0))


func _siege() -> ValleySiege:
	var zzt := Time.get_ticks_usec()
	return _host().get_node_or_null(ValleySiege.NODE_NAME) as ValleySiege if _host() != null else null


func frame(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_look_t -= dt
	zzt = LoadTrace.zz(zzt, "war_messenger.gd frame:199")
	if _look_t <= 0.0 or campaign._now() != _looked:
		_look_t = LOOK_S
		_looked = campaign._now()
		_look_over()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd frame:203")
	var p := walker()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd frame:204")
	if p != null and not campaign.away_below():
		_walk(p, dt)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd frame:206")
	_draw(dt)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd frame:207")
	_sync_prompt()


## Twice a second: whose errand is over, whose is late, and who sets out next.
func _look_over() -> void:
	var zzt := Time.get_ticks_usec()
	var slot := campaign.local_slot()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:213")
	var s := campaign._session()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:214")
	var town := int(s.get(&"active_settlement_id")) if s != null else 0
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:215")
	if town != _town:
		_town = town
		reset()
		_look_t = LOOK_S
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:219")
	var desk := campaign._desk()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:220")
	var issued := hash(desk.last_result(slot)) if desk != null else 0
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:221")
	if issued != _issued:                   # a decree may have settled the matter he comes about
		_issued = issued
		campaign.look_again()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:224")
	var now := campaign._now()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:225")
	var rung := ring()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:226")
	var w := _word(slot)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:227")
	if not w.is_empty():
		var runner := _person("word", "")
		if not let_in("word", 0, rung) and (runner == null or runner.state != "here"):
			_leave_word(slot, String(w.text), "messenger.ringed")
		elif now - int(w.get("since", 0)) >= LATE_MIN:
			_leave_word(slot, String(w.text), "messenger.left")
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:233")
	for q: Dictionary in campaign.queued():
		if brings(q):
			var by := _person(String(q.kind), String(q.key))
			if is_late(q, now) or (not let_in(String(q.kind), int(q.get("from", 0)), rung) and (by == null or by.state == "coming")):
				q["by_card"] = true
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:238")
	for p: Person in people:
		_errand_over(slot, p)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:240")
	_wait_at_inn(slot, rung)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:241")
	var last := walker()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:242")
	if last != null and last.state == "leaving" and _may_vanish(last) and not _errands(slot).is_empty():
		people.erase(last)
		last = null
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _look_over:245")
	if last == null:
		_next(slot, now)


func _errands(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = campaign.queued().filter(func(q: Dictionary) -> bool: return brings(q))
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _errands:251")
	if not _word(slot).is_empty():
		out.append({"kind": "word", "key": ""})
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _errands:253")
	return out


func _errand_over(slot: int, p: Person) -> void:
	var zzt := Time.get_ticks_usec()
	if p.state == "leaving" or p.state == "to_post" and campaign.call_waits(slot, p.key):
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _errand_over:259")
	if p.kind == "word":
		if _word(slot).is_empty():
			p.turn_to("leaving")
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _errand_over:263")
	if campaign.is_asking(p.kind, p.key):
		return                                  # his card is open
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _errand_over:265")
	var q := campaign.queued_card(p.kind, p.key)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _errand_over:266")
	if not q.is_empty():
		if bool(q.get("by_card", false)) and p.state == "coming":
			p.turn_to("leaving")                # not found in time: the card opens by itself, and he goes home
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _errand_over:270")
	if p.kind == "call" and campaign.call_waits(slot, p.key):
		if p.state != "waiting":
			p.turn_to("to_post")
			campaign._caption(ValleyWarCampaign.words("call.waits"))
	elif p.state != "waiting" or walker() == null:
		p.turn_to("leaving")


## A rider who was let wait and has no body (after a load, or the card had opened by itself) stands by the inn already.
func _wait_at_inn(slot: int, rung: int) -> void:
	var zzt := Time.get_ticks_usec()
	if rung != 0 or _leader() == null:
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _wait_at_inn:282")
	for key: String in campaign.waiting_calls(slot):
		if _person("call", key) == null:
			var p := _new_person("call", key)
			p.pos = _inn_spot(p)
			p.yaw = _inn_yaw()
			p.state = "waiting"
			people.append(p)


func _new_person(kind: String, key: String) -> Person:
	var zzt := Time.get_ticks_usec()
	var p := Person.new()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _new_person:293")
	_ids += 1
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _new_person:294")
	p.id = _ids
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _new_person:295")
	p.kind = kind
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _new_person:296")
	p.key = key
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _new_person:297")
	return p


## The most urgent errand's man sets out. The hour he is waited for runs from here, also when he cannot come (the ruler is
## below ground, or on the road with the host): then the card opens by itself in its time.
func _next(slot: int, now: int) -> void:
	var zzt := Time.get_ticks_usec()
	var errands := _errands(slot)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:304")
	var i := first(errands)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:305")
	if i < 0:
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:307")
	var e: Dictionary = errands[i]
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:308")
	var kind := String(e.kind)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:309")
	if kind != "word":
		if int(e.get("since", 0)) == 0:
			campaign.set_out_at(e, now)
		if not (campaign.slot_state(slot)["march"] as Dictionary).is_empty() or campaign._busy():
			return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:314")
	if campaign.away_below():
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:316")
	var who := String(e.get("from_name", ""))
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:317")
	var p := _person(kind, String(e.key))       # the rider by the inn comes from there
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:318")
	if p == null:
		if ValleyMatters.runner_out(_host()) or PlotLife.afoot(_host()):       # one messenger at a time: the town's own runner is out, or a plotter
			return
		var at := _way_in()
		if at == Vector3.INF:
			return
		p = _new_person(kind, String(e.key))
		p.pos = at
		people.append(p)
		var a := _leader()
		p.yaw = atan2(a.global_position.x - at.x, a.global_position.z - at.z)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:329")
	p.turn_to("coming")
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _next:330")
	campaign._caption(_say(kind, "coming", who))


static func _say(kind: String, what: String, who := "") -> String:
	var zzt := Time.get_ticks_usec()
	var t := ValleyWarCampaign.words("%s.%s" % [ROLES[kind].words, what])
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _say:335")
	return t % who if t.contains("%s") else t


## Where he comes into being: where the road enters the town (from the camp, in a ringed one), out of the lord's sight.
func _way_in() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var a := _leader()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _way_in:341")
	if a == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _way_in:343")
	var me := a.global_position
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _way_in:344")
	var fwd := Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y))
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _way_in:345")
	var road := _road_in()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _way_in:346")
	var best := Vector3.INF
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _way_in:347")
	var best_s := INF
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _way_in:348")
	for i in 16:
		var ang := TAU * float(i) / 16.0
		var p := me + Vector3(sin(ang), 0.0, cos(ang)) * SPAWN_M
		if WalkRound.nav().box_index_at(Vector2(p.x, p.z)) >= 0 or not _stands(p):
			continue
		var s := Vector2(p.x - road.x, p.z - road.z).length() + (60.0 if (p - me).normalized().dot(fwd) > 0.2 else 0.0)
		if s < best_s:
			best_s = s
			best = p
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _way_in:357")
	return _on_ground(best) if best != Vector3.INF else best


func _road_in() -> Vector3:
	var zzt := Time.get_ticks_usec()
	if ring() != 0:
		return _siege().camp_pos()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _road_in:363")
	var stone: Variant = ValleyWaystoneStones.stone_of(_host(), ValleyRoadTravel.TRAVEL_WAYSTONE)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _road_in:364")
	return stone if stone is Vector3 else Vector3.ZERO


## Beside the inn's door, clear of its step (whoever wants a bed is not in the rider's reach there).
func _inn_spot(who: Person) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var e := _inn()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _inn_spot:370")
	if e.is_empty():
		return _on_ground(WalkRound.outside3(_road_in()))
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _inn_spot:372")
	var out: Vector3 = e["out_dir"]
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _inn_spot:373")
	var at: Vector3 = (e["door"] as Vector3) + out * 4.5 + Vector3(out.z, 0.0, -out.x) * 5.5
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _inn_spot:374")
	var taken: Array[Vector2] = []
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _inn_spot:375")
	for p: Person in people:
		if p != who and p.state == "waiting":
			taken.append(Vector2(p.pos.x, p.pos.z))
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _inn_spot:378")
	var free := WalkRound.room(Vector2(at.x, at.z), taken, 1.2)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _inn_spot:379")
	return _on_ground(Vector3(free.x, at.y, free.y))


func _inn_yaw() -> float:
	var zzt := Time.get_ticks_usec()
	var e := _inn()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _inn_yaw:384")
	return atan2((e["out_dir"] as Vector3).x, (e["out_dir"] as Vector3).z) if not e.is_empty() else 0.0


func _inn() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := _host().get_node_or_null(FlagonDoor.NODE_NAME) as FlagonDoor
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _inn:389")
	return d.entry() if d != null else {}


func _stands(p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var w: Variant = _host().get(&"world")
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _stands:394")
	if w == null or not is_instance_valid(w):
		return true
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _stands:396")
	if (w as Object).has_method(&"river_edge_at") and float((w as Object).call(&"river_edge_at", p.x, p.z)) < 1.5:
		return false
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _stands:398")
	return not (w as Object).has_method(&"is_walkable") or bool((w as Object).call(&"is_walkable", _on_ground(p)))


func _on_ground(p: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var w: Variant = _host().get(&"world")
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_ground:403")
	var y := float((w as Object).call(&"ground_y_at", p.x, p.z)) if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at") else p.y
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_ground:404")
	return Vector3(p.x, y, p.z)


func _facing() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var a := _leader()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _facing:409")
	return Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y)) if a != null else Vector3.FORWARD


## On his way out, far enough and where the lord does not look: the next may come.
func _may_vanish(p: Person) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _leader()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _may_vanish:415")
	if a == null or campaign.away_below():
		return true
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _may_vanish:417")
	return p.pos.distance_to(a.global_position) >= GONE_M and not RoadLifeView.in_sight(RoadLifeMix.doc().get("view", {}) as Dictionary, a.global_position, _facing(), p.pos)


func _walk(p: Person, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := _leader()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:422")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:424")
	p.t += dt
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:425")
	p.path_t -= dt
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:426")
	var goal := a.global_position
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:427")
	if p.state == "leaving":
		goal = _road_in()
		if p.pos.distance_to(goal) < 2.0 or p.pos.distance_to(a.global_position) > 90.0 or p.t > STUCK_S:
			people.erase(p)
			return
	elif p.state == "to_post":
		goal = _inn_spot(p)
		if Vector2(goal.x - p.pos.x, goal.z - p.pos.z).length() < 0.6 or p.t > STUCK_S:
			p.yaw = _inn_yaw()
			p.turn_to("waiting")
			return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:438")
	var d := Vector2(goal.x - p.pos.x, goal.z - p.pos.z).length()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:439")
	var seeks := p.state == "coming" or p.state == "here"
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:440")
	if seeks and d <= STOP_M:
		if p.state != "here":
			p.turn_to("here")
			campaign._caption(_say(p.kind, "here"))
		p.yaw = lerp_angle(p.yaw, atan2(goal.x - p.pos.x, goal.z - p.pos.z), minf(1.0, dt * 8.0))
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:446")
	if p.state == "here":
		if d <= REACH_M:
			return
		p.turn_to("coming")
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:450")
	if p.path_t <= 0.0 or p.path.is_empty():
		p.path = WalkRound.nav().find_path(Vector2(p.pos.x, p.pos.z), Vector2(goal.x, goal.z))
		p.path_t = REPATH_S
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:453")
	var here := Vector2(p.pos.x, p.pos.z)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:454")
	while p.path.size() > 1 and here.distance_to(p.path[0]) < 0.6:
		p.path.remove_at(0)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:456")
	if p.path.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:458")
	var to := p.path[0] - here
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:459")
	var step := to.limit_length(_pace(p, d) * dt)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:460")
	p.yaw = lerp_angle(p.yaw, atan2(to.x, to.y), minf(1.0, dt * 8.0))
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _walk:461")
	p.pos = _on_ground(Vector3(p.pos.x + step.x, p.pos.y, p.pos.z + step.y))


func _pace(p: Person, left_m: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float(ROLES[p.kind].mps) if p.state == "coming" and left_m >= 5.0 else WALK_MPS


## Their bodies: parties of one, by the road's own view (a gait, a lantern at night, no popping in view).
func _draw(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _draw:472")
	if _view == null or not is_instance_valid(_view):
		if people.is_empty():
			return
		var ad: Variant = _host().get(&"ai_director")
		if not (ad is AiDirector) or not is_instance_valid(ad) or (ad as AiDirector).rigs == null:
			return
		_view = RoadLifeView.new()
		(ad as AiDirector).add_child(_view)
		var w: Variant = _host().get(&"world")
		_view.setup((ad as AiDirector).rigs, {"world_seed": (ad as AiDirector).world_seed, "culture": String(w.get(&"culture_id")) if w != null else "hearthfolk",
			"npc_mat": w.get(&"_npc_mat") if w != null else null, "npc_glow": w.get(&"_npc_glow") if w != null else null,
			"ground": func(x: float, z: float) -> float: return _on_ground(Vector3(x, 0.0, z)).y})
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _draw:484")
	var a := _leader()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _draw:485")
	var hour := (campaign._now() / 60) % 24
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _draw:486")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _draw:487")
	for p: Person in people:
		rows.append({"sid": "messenger%d" % p.id, "id": 90000 + p.id, "kind": "courier", "role": String(ROLES[p.kind].role), "prop": String(ROLES[p.kind].prop), "people": 1, "pos": p.pos, "yaw": p.yaw,
			"state": "halt" if p.state == "here" else "shelter" if p.state == "waiting" else "moving", "speed_mps": _pace(p, INF), "night": hour < 6 or hour >= 19, "lantern": true})
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _draw:490")
	_view.update(dt, rows, a.global_position if a != null else pos, _facing())


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	if _view != null and is_instance_valid(_view):
		_view.queue_free()


# ------------------------------------------------------------------ hearing him

## Whom the interact key would hear now: the nearest in reach who has something to say.
func _near() -> Person:
	var zzt := Time.get_ticks_usec()
	var a := _leader()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _near:503")
	if a == null or people.is_empty() or _words_taken():
		return null
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _near:505")
	var slot := campaign.local_slot()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _near:506")
	var best: Person = null
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _near:507")
	var best_d := REACH_M
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _near:508")
	for p: Person in people:
		if p.state == "leaving" or p.state == "to_post" or not _has_word(slot, p):
			continue
		var d := Vector2(a.global_position.x - p.pos.x, a.global_position.z - p.pos.z).length()
		if d <= best_d:
			best_d = d
			best = p
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _near:515")
	return best if best != null and not ValleyKeyGate.yields(_host(), best_d) else null


func _has_word(slot: int, p: Person) -> bool:
	var zzt := Time.get_ticks_usec()
	if p.kind == "word":
		return not _word(slot).is_empty()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _has_word:521")
	return brings(campaign.queued_card(p.kind, p.key)) if not campaign.queued_card(p.kind, p.key).is_empty() else p.state == "waiting" and campaign.call_waits(slot, p.key)


## The lord stands at something that has the key itself (the siege lines, the muster rail): it keeps it, and the man, who
## follows, is heard a few steps on.
func _words_taken() -> bool:
	var zzt := Time.get_ticks_usec()
	var h: Variant = _host().get(&"hud") if _host() != null else null
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _words_taken:528")
	if h == null or not is_instance_valid(h) or not (h as Object).has_method(&"prompt_is_manual"):
		return false
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _words_taken:530")
	return bool((h as Object).call(&"prompt_is_manual")) and String((h as Object).call(&"prompt_text")) != last_prompt


func is_card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _sync_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	var p := _near() if not is_card_open() and not campaign.is_card_open() else null
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _sync_prompt:539")
	var txt := "" if p == null else "[@interact] %s" % _say(p.kind, "again" if p.state == "waiting" else "prompt")
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _sync_prompt:540")
	_prompt_owned = ValleyKeyGate.put_words(_host(), txt, last_prompt, _prompt_owned)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _sync_prompt:541")
	last_prompt = txt


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if campaign == null or _host() == null or not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _unhandled_input:547")
	if _host().has_method(&"_is_any_modal_open") and bool(_host().call(&"_is_any_modal_open")):
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _unhandled_input:549")
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true):
		var p := _near()
		if p != null:
			if p.kind == "word":
				hear()
			else:
				campaign.hear(p.kind, p.key)
			_look_t = 0.0
			get_viewport().set_input_as_handled()


## The runner's own card.
func hear() -> void:
	var zzt := Time.get_ticks_usec()
	var slot := campaign.local_slot()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd hear:563")
	var w := _word(slot)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd hear:564")
	if w.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "war_messenger.gd hear:566")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "MessengerCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd hear:572")
	_card.bind(_host().get(&"hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd hear:573")
	var s := campaign._session()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd hear:574")
	var purse := int(s.surfaces.coin_of(slot)) if s.surfaces.has_player(slot) else 0
	zzt = LoadTrace.zz(zzt, "war_messenger.gd hear:575")
	_card.present({"title": ValleyWarCampaign.words("messenger.title"), "subtitle": "", "body": ValleyWarCampaign.words("messenger.body") % String(w.text), "facts": [],
		"choices": [{"id": "messenger_tip", "text": ValleyWarCampaign.words("messenger.tip") % TIP_CP, "hint": ValleyWarCampaign.words("messenger.tip_hint"), "enabled": purse >= TIP_CP},
			{"id": "messenger_go", "text": ValleyWarCampaign.words("messenger.go"), "hint": "", "enabled": true}],
		"show_hints": true, "realm_material": ValleyWarCampaign.words("card_material")})
	zzt = LoadTrace.zz(zzt, "war_messenger.gd hear:579")
	if _host().has_method(&"sync_modal_input_state"):
		_host().call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := campaign.local_slot()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_choice:585")
	if id == "messenger_tip":
		var s := campaign._session()
		s.surfaces.credit_coin(slot, -TIP_CP)
		if s.purse != null:
			s.purse.reconcile(slot)
		if s.deeds != null:
			s.deeds.reconcile_purse(slot)
			s.deeds.call(&"record", slot, &"Gift", {"magnitude": 0.2, "subkind": "messenger", "amount": TIP_CP})
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_choice:593")
	_card.dismiss()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_choice:594")
	_on_dismissed()                      # a card closed by its own choice does not say so


func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	var slot := campaign.local_slot()
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_dismissed:599")
	var w := _word(slot)
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_dismissed:600")
	if not w.is_empty():
		campaign.word_out(slot, String(w.text), "")
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_dismissed:602")
	campaign.slot_state(slot)["word"] = {}
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_dismissed:603")
	_look_t = 0.0
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _on_dismissed:604")
	if _host() != null and _host().has_method(&"sync_modal_input_state"):
		_host().call(&"sync_modal_input_state", true)


## Nobody heard him: the word is out at the board, `how` in the theme's words.
func _leave_word(slot: int, text: String, how: String) -> void:
	var zzt := Time.get_ticks_usec()
	campaign.slot_state(slot)["word"] = {}
	zzt = LoadTrace.zz(zzt, "war_messenger.gd _leave_word:611")
	campaign.word_out(slot, text, how)
