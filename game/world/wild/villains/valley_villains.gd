class_name ValleyVillains
extends RefCounted
## Cloud Y part 2: the ValleyLife provider "villains" (docs/cloud/y/VILLAINS.md). In the walked valley the player
## meets the villains VillainRoll casts from the live Chronicle:
##   - a wanted post beside the notice board (WANTED_POS): expose, take up a bounty, hand over or ransom a captive;
##     their rise and fall also reach the board's proclamations, the notice feed and the journal's rumours;
##   - the bandit chief (or robber baron) at their lookout above the watchtower camp (LOOKOUT_POS, the switchback
##     road, outside the camp's aggro ring): talk (evidence), pay off, join or leave the band, seize a weak chief, or
##     challenge them to a fight with a real EncounterActor (ValleyCombatEncounters.spawn_battle_fighter); a kill is
##     DEED_KILL_BANDIT_CAPTAIN through QuestDirector, naming the Chronicle person, who dies there;
##   - in a land without a throne (a free city, a council) a guild master at his counter in the town (COUNTER_POS):
##     the same choices but the fight; a syndic for sale has the tyrant's places, with his own words;
##   - the cult leader at the quarry hollow (HOLLOW_POS), the same choices;
##   - a usurper at their camp on the west road (HALL_POS), the same choices;
##   - whoever a villain sends when a crime of the player's has reached them (WORD_POS, VillainEars): one messenger at a
##     time beside the wanted post, with an offer, a warning or a price;
##   - a tyrant holding the valley's town: a patrol on the highroad (PATROL_POS) that demands a levy from the purse,
##     a resistance contact on the west road (CONTACT_POS) who gives evidence, takes gifts and leads a rising (session
##     R's PlotDesk when it is bound, else a bounded abstract rising whose odds and draw are VillainRoll's), and fear
##     in every mood of the town (TownPressure "tyrant", fed by ValleyDeeds.update_town_pressure).
## Every act is recorded in the Chronicle as a deed (submit_deed: accuse, bribe, recruit, imprison, free, defeat).
## The encounter contract (COMMON.md): encounter_hooks (highwaymen with the chief's name, cultists, a patrol) and
## on_encounter_outcome (a won fight costs the band men and earns a grudge).
##
## MULTIPLAYER_READY: everything is for lv.local_slot; the villains are VillainRoll's shared state on the session.

const NAME := "villains"
const ID_PREFIX := "villains:"
## Where the player meets them (valley metres; roads from valley_landscape_builder.gd).
const WANTED_POS := Vector3(9.5, 0.0, -22.5)      # 3 m east of ValleyDeeds.NOTICE_BOARD_POS: its own post, never the board's pick
const LOOKOUT_POS := Vector3(-66.0, 0.0, 156.0)   # south_watchtower_switchback, 29 m from the camp (aggro 22 m)
const HOLLOW_POS := Vector3(12.0, 0.0, -148.0)    # north_quarry_road, the quarry hollow
const PATROL_POS := Vector3(46.0, 0.0, -5.0)      # east_caravan_highroad just past the town
const CONTACT_POS := Vector3(-30.0, 0.0, 3.5)     # west_bridge_mill road, by the last houses
const HALL_POS := Vector3(-150.0, 0.0, 38.5)      # west_bridge_mill past the bridge: the claimant's camp
const WORD_POS := Vector3(12.6, 0.0, -24.6)       # a step behind the wanted post: whoever has word for the player waits here
const COUNTER_POS := Vector3(-8.5, 0.0, 9.5)      # a guild master's door, on the south side of the green
const REACH_M := 2.6
const POLL_S := 1.0                               # how often the provider looks at the Chronicle's day
## Deed kinds (chronicle/src/core_tokens.h DeedKind): what the Chronicle records for each act.
const DK_BRIBE := 12
const DK_FREE := 17
const DK_IMPRISON := 18
const DK_ACCUSE := 25
const DK_RECRUIT := 26
const DK_DEFEAT := 33
## The chief in a fight: a hard but fair duel (the camp's cleaver is 105 hp).
const CHIEF_HP := 90.0
const CHIEF_DAMAGE := 14.0

var _poll_t := 0.0
var _card: InteractionCardPresenter = null
var _lv_ref: WeakRef = null
var _ctx: Dictionary = {}                 # the open card: {spot, vid, board_i}
var _fight: Dictionary = {}               # {vid, fid, slot}
var _bodies: Node3D = null
var _body_sig := ""
var last_result: Dictionary = {}          # the last act's result (tests and the doc read it)
var deeds_sent: Array[Dictionary] = []    # {kind, target, ok} for every deed this provider submitted


# ------------------------------------------------------------------ the Chronicle snapshot

## The pure model's input from the live Chronicle (see VillainRoll's header). {} when no Chronicle.
static func snapshot(session: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = snapshot_q153(session)
	ValleyLife.QE("valley_villains.snapshot", _qt)
	return _qr


static func snapshot_q153(session: Object) -> Dictionary:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	if ch == null:
		return {}
	var sid := AwayTown.home_of(session) if AwayTown.is_away(session) else int(session.get(&"active_settlement_id"))   # cloud Y: theirs is the home town
	var setl := {}
	var realm := 0
	for s_v: Variant in ch.call(&"get_settlements"):
		var s: Dictionary = s_v
		setl[int(s["id"])] = {"x": int(s.get("x", 0)), "z": int(s.get("z", 0)), "unrest": float(s.get("unrest", 0.0)), "name": String(s.get("name", ""))}
		if int(s["id"]) == sid:
			realm = int(s.get("owner", 0))
	var realms: Array = ch.call(&"get_realms")
	var realm_name := ""
	for r: Variant in realms:
		if int((r as Dictionary).get("id", 0)) == realm:
			realm_name = String((r as Dictionary).get("name", ""))
	var home_name := String(session.call(&"settlement_name", sid)) if session.has_method(&"settlement_name") else ""
	return {"seed": int(session.get(&"world_seed")), "day": int(ch.call(&"get_tick")) / VillainRoll.TICKS_PER_DAY, "home": sid,
		"home_name": home_name, "realm": realm, "realm_name": realm_name, "settlements": setl, "realms": realms,
		"players": (ch.call(&"players") as Array).map(func(p: Variant) -> int: return int((p as Dictionary).get("person", 0))) if ch.has_method(&"players") else [],
		"notables": ch.call(&"get_notables", 0), "lairs": ch.call(&"get_sites", "lair"),
		"kept_out": JourneyWilds.villains_kept_out(JourneyWilds.rules_of(session))}


## A live guild master's goods are dear at the town's stalls (VillainRoll.dear_bp), after the Chronicle's own prices are set
## (ValleySession._sync_market_prices_from_chronicle). His fall is a lower price.
static func apply_market(session: Object, sid: int) -> void:
	var _qt := ValleyLife.QB()
	apply_market_q153(session, sid)
	ValleyLife.QE("valley_villains.apply_market", _qt)


static func apply_market_q153(session: Object, sid: int) -> void:
	var r := VillainRoll.of(session)
	var surf: Variant = session.get(&"surfaces") if session != null else null
	if r == null or not (surf is Object) or surf == null:
		return
	var m: Dictionary = (surf as Object).get(&"market").price_mult_bp
	var dear := r.dear_bp(sid)
	for g: String in dear:
		if m.has(StringName(g)):
			m[StringName(g)] = clampi(int(m[StringName(g)]) * (ValleySurfaces.BP + int(dear[g])) / ValleySurfaces.BP, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)


static func _roll(lv: Node) -> VillainRoll:
	var _qt := ValleyLife.QB()
	var _qr: VillainRoll = _roll_q153(lv)
	ValleyLife.QE("valley_villains._roll", _qt)
	return _qr


static func _roll_q153(lv: Node) -> VillainRoll:
	var s: Variant = lv.get(&"session") if lv != null else null
	return VillainRoll.of(s as Object) if s is Object else null


## Brings the villains up to the Chronicle's day and tells the slot what changed. Returns the days stepped.
func sync(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = sync_q153(lv)
	ValleyLife.QE("valley_villains.sync", _qt)
	return _qr


func sync_q153(lv: Node) -> int:
	var r := _roll(lv)
	if r == null:
		return 0
	var snap := snapshot(lv.get(&"session"))
	if snap.is_empty():
		return 0
	var n := 0
	if r.day < 0 or int(snap["day"]) > r.day:
		n = r.advance(snap)
	_names_home = String(snap.get("home_name", ""))
	_names_realm = String(snap.get("realm_name", ""))
	_surface(lv, r, int(snap["day"]))
	return n

var _names_home := ""
var _names_realm := ""


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q153(lv, dt)
	ValleyLife.QE("valley_villains.on_valley_tick", _qt)


func on_valley_tick_q153(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_poll_t -= dt
	if _poll_t <= 0.0:
		_poll_t = POLL_S
		sync(lv)
		_listen(lv)
		_ears(lv)
		_sync_bodies(lv)
		_sync_truce(lv)
	_watch_fight(lv)


## Play review 7 (lane N fights): while the outlaw chief waits at his lookout to parley, the camp's men keep to their
## camp: a player standing there is the chief's guest (ValleyCombatEncounters.truce_zones). None in a challenge.
const TRUCE_ID := "villain_chief_lookout"
const TRUCE_M := 10.0

func _sync_truce(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_sync_truce_q153(lv)
	ValleyLife.QE("valley_villains._sync_truce", _qt)


func _sync_truce_q153(lv: Node) -> void:
	var enc: Object = lv.get(&"combat_encounters")
	if enc == null or not is_instance_valid(enc) or not enc.has_method(&"set_truce"):
		return
	var r := _roll(lv)
	if r != null and r.live_of("outlaw") != "" and _fight.is_empty():
		enc.call(&"set_truce", TRUCE_ID, LOOKOUT_POS, TRUCE_M)
	else:
		enc.call(&"clear_truce", TRUCE_ID)


# ------------------------------------------------------------------ words

func args_of(lv: Node, r: VillainRoll, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = args_of_q153(lv, r, id)
	ValleyLife.QE("valley_villains.args_of", _qt)
	return _qr


func args_of_q153(lv: Node, r: VillainRoll, id: String) -> Dictionary:
	var v: Dictionary = r.villains.get(id, {})
	var kind := String(v.get("kind", ""))
	var a := {"name": String(v.get("name", "")), "kind": kind, "title": VillainRoll.word("kinds.%s.title" % kind),
		"realm": _names_realm, "home": _names_home, "ruler": String(v.get("name", "")),
		"rival": String(v.get("rival_name", "")) if String(v.get("rival_name", "")) != "" else _names_realm,
		"followers": int(round(float(v.get("followers", 0.0)))), "state": VillainRoll.word("states.%s" % String(v.get("state", "")))}
	a["band"] = VillainRoll.word("kinds.%s.band" % kind)
	a["goal"] = VillainRoll.word("kinds.%s.goal" % kind, a)
	a["lair"] = VillainRoll.word("kinds.%s.haunt" % kind, a)
	a["slot"] = int(lv.get(&"local_slot")) if lv != null else 0
	return a


# ------------------------------------------------------------------ telling (notices, rumours, the board)

func _surface(lv: Node, r: VillainRoll, d: int) -> void:
	var _qt := ValleyLife.QB()
	_surface_q153(lv, r, d)
	ValleyLife.QE("valley_villains._surface", _qt)


func _surface_q153(lv: Node, r: VillainRoll, d: int) -> void:
	var session: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	# Who was already about when the journey began is on the boards and in the town's talk; only news is cried on screen.
	var opening := r.posted.is_empty()
	for e: Dictionary in r.log:
		var key := "%d:%s:%s" % [int(e["day"]), String(e["id"]), String(e["what"])]
		if r.posted.has(key) or not r.villains.has(String(e["id"])):
			continue
		r.posted[key] = true
		var what := String(e["what"])
		var a := args_of(lv, r, String(e["id"]))
		var by_slot := int(e.get("slot", (r.villains[String(e["id"])] as Dictionary).get("by_slot", -1)))
		a["by"] = VillainRoll.word("notices.by_you") if by_slot == slot else _names_realm
		a["foe"] = String(e.get("foe", ""))
		var text := VillainRoll.word("notices." + what, a)
		if text == "notices." + what:
			continue
		var tick := d * VillainRoll.TICKS_PER_DAY
		var nf: Object = session.get(&"notice_feed")
		var sid := int(session.get(&"active_settlement_id"))
		if nf != null and nf.has_method(&"push_notice") and not (opening and what == "risen") and what != "clash":   # their quarrels are the town's talk, not the player's business
			nf.call(&"push_notice", slot, "event.Villain", {"text": text, "settlement_id": sid, "player_settlement_id": sid,
				"in_settlement": true, "tick": tick, "importance": 0.6})
		var ql: Object = session.get(&"quest_log")
		if ql != null:
			ql.call(&"record_rumor", slot, {"rumor_id": "villain_" + key, "settlement_id": sid, "tick": tick, "text": text})
		var bd: Variant = session.get(&"quest_board")
		if bd is Object and bd != null and what in ["risen", "exposed", "fallen", "slain", "overthrown", "captured"]:
			var procs: Array = (bd as Object).get(&"proclamations")
			procs.push_front({"quest_id": "villain:" + key, "kind": "villain", "source": NAME, "title": "%s: %s" % [String(a["title"]), String(a["name"])],
				"text": text, "tick": tick, "date": ChronicleFormat.format_calendar_tick(tick), "settlement_id": sid})
			if procs.size() > ValleyQuestBoard.MAX_PROCLAMATIONS:
				procs.resize(ValleyQuestBoard.MAX_PROCLAMATIONS)


# ------------------------------------------------------------------ where they are met

static func _at(lv: Node, p: Vector3, y: float) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _at_q153(lv, p, y)
	ValleyLife.QE("valley_villains._at", _qt)
	return _qr


static func _at_q153(lv: Node, p: Vector3, y: float) -> Vector3:
	return Vector3(p.x, y, p.z)


func spots(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = spots_q153(lv)
	ValleyLife.QE("valley_villains.spots", _qt)
	return _qr


func spots_q153(lv: Node) -> Array:
	var r := _roll(lv)
	if r == null or AwayTown.is_away(lv):   # cloud Y: their haunts are round the home town
		return []
	var out: Array = []
	if not r.order.is_empty():
		out.append({"spot": "board", "vid": "", "at": WANTED_POS})
	var o := r.live_of("outlaw")
	var w := VillainEars.word(r, int(lv.get(&"local_slot")))
	if not w.is_empty():
		out.append({"spot": "word", "vid": String(w["vid"]), "at": WORD_POS})
	if o != "" and _fight.is_empty():
		out.append({"spot": "lair", "vid": o, "at": LOOKOUT_POS})
	var c := r.live_of("cult")
	if c != "":
		out.append({"spot": "lair", "vid": c, "at": HOLLOW_POS})
	var u := r.live_of("usurper")
	if u != "" and _fight.is_empty():
		out.append({"spot": "lair", "vid": u, "at": HALL_POS})
	var m := r.live_of("monopolist")
	if m != "" and not _met_elsewhere(lv, int((r.villains[m] as Dictionary)["person"])):
		out.append({"spot": "lair", "vid": m, "at": COUNTER_POS})
	var t := r.live_of("tyrant")
	if t != "":
		out.append({"spot": "patrol", "vid": t, "at": PATROL_POS})
		out.append({"spot": "contact", "vid": t, "at": CONTACT_POS})
	return out


## A story meets this person somewhere today: then nobody sits at the counter.
static func _met_elsewhere(lv: Node, person: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _met_elsewhere_q153(lv, person)
	ValleyLife.QE("valley_villains._met_elsewhere", _qt)
	return _qr


static func _met_elsewhere_q153(lv: Node, person: int) -> bool:
	var e := StoryEngine.of(lv.get(&"session"))
	return e != null and e.meetings(int(lv.get(&"local_slot"))).any(func(m: Dictionary) -> bool: return int((m["who"] as Dictionary).get("ref", 0)) == person)


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q153(lv, pos, _fwd)
	ValleyLife.QE("valley_villains.interact_candidates", _qt)
	return _qr


func interact_candidates_q153(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	for s: Dictionary in spots(lv):
		var at: Vector3 = s["at"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() > REACH_M * 3.0:
			continue
		out.append({"id": "%s%s:%s" % [ID_PREFIX, String(s["spot"]), String(s["vid"])], "spot": String(s["spot"]), "vid": String(s["vid"]),
			"pos": _at(lv, at, pos.y), "reach": REACH_M, "fixed": true})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q153(lv, t)
	ValleyLife.QE("valley_villains.interact_prompt", _qt)
	return _qr


func interact_prompt_q153(lv: Node, t: Dictionary) -> String:
	var r := _roll(lv)
	if r == null:
		return ""
	var a := args_of(lv, r, String(t.get("vid", "")))
	match String(t.get("spot", "")):
		"board":
			return VillainRoll.word("board.prompt")
		"lair":
			return VillainRoll.word("hold.prompt", a)
		"patrol":
			return VillainRoll.word("patrol.prompt", a)
		"contact":
			return VillainRoll.word("resistance.prompt", a)
		"word":
			var w := VillainEars.word(r, int(lv.get(&"local_slot")))
			return VillainRoll.word("word.%s.prompt" % String(w.get("role", ""))) if not w.is_empty() else ""
	return ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q153(lv, t)
	ValleyLife.QE("valley_villains.use_interact_target", _qt)
	return _qr


func use_interact_target_q153(lv: Node, t: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	sync(lv)
	var spot := String(t.get("spot", ""))
	if spot == "" or (spot == "word" and VillainEars.word(_roll(lv), int(lv.get(&"local_slot"))).is_empty()):
		return false
	_ctx = {"spot": spot, "vid": String(t.get("vid", "")), "board_i": 0}
	_present(lv)
	return true


## Where a villain is met at home (the tyrant sends a patrol instead).
static func haunt_of(r: VillainRoll, vid: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = haunt_of_q153(r, vid)
	ValleyLife.QE("valley_villains.haunt_of", _qt)
	return _qr


static func haunt_of_q153(r: VillainRoll, vid: String) -> Vector3:
	if String((r.villains[vid] as Dictionary).get("kind", "")) == "monopolist":
		return COUNTER_POS
	match VillainEars.role_of(r, vid):
		"cult":
			return HOLLOW_POS
		"usurper":
			return HALL_POS
	return LOOKOUT_POS


# ------------------------------------------------------------------ what they hear (VillainEars)

const WORD_NOTICE_KEY := "event.VillainWord"
## Somebody has come for this player about their own act: said at once and to them alone, never on the notice board.
const WORD_NOTICE := {"urgency": "now", "toast_when": "", "channels": ["on_screen_notice"]}

var _heard_on: WeakRef = null             # the ValleyDeeds this provider listens to


## Listens to the session's deeds (again after a load that made new ones).
func _listen(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_listen_q153(lv)
	ValleyLife.QE("valley_villains._listen", _qt)


func _listen_q153(lv: Node) -> void:
	var s: Object = lv.get(&"session")
	var dl: Variant = s.get(&"deeds") if s != null else null
	if not (dl is ValleyDeeds) or (_heard_on != null and _heard_on.get_ref() == dl):
		return
	_heard_on = weakref(dl)
	if not (dl as ValleyDeeds).deed_recorded.is_connected(_on_deed):
		(dl as ValleyDeeds).deed_recorded.connect(_on_deed)


## A deed was done in the walked town: a crime starts on its way to those it concerns.
func _on_deed(rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_deed_q153(rec)
	ValleyLife.QE("valley_villains._on_deed", _qt)


func _on_deed_q153(rec: Dictionary) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	var r := _roll(lv)
	if r == null or AwayTown.is_away(lv) or not (String(rec.get("kind", "")) in ["Theft", "Arson"]):
		return
	var s: Object = lv.get(&"session")
	var keeper := int(rec.get("victim", 0))
	var store: Object = (s.get(&"deeds") as ValleyDeeds).store
	VillainEars.hear(r, int(rec.get("slot", 0)), int(s.get(&"world_seed")), {"kind": String(rec["kind"]), "route": VillainEars.route_of(rec),
		"ev": int(rec.get("event", 0)), "keeper": keeper, "keeper_name": String(store.call(&"first_name", keeper)) if keeper != 0 and store != null else "",
		"taken": _taken_by(rec, store), "tick": int(s.get(&"chronicle").call(&"get_tick"))})


## What a theft took: the record's coin is written after the signal, so the people's own event is read.
static func _taken_by(rec: Dictionary, store: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _taken_by_q153(rec, store)
	ValleyLife.QE("valley_villains._taken_by", _qt)
	return _qr


static func _taken_by_q153(rec: Dictionary, store: Object) -> int:
	if rec.has("coin"):  # theme-lint: ok (ValleyDeeds record key)
		return int(rec["coin"])  # theme-lint: ok (ValleyDeeds record key)
	var ev: Dictionary = store.call(&"event", int(rec.get("event", 0))) if store != null else {}
	var pay: Array = ev.get("payload", [])
	return int(pay[0]) if not pay.is_empty() else 0


func _word_ctx(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _word_ctx_q153(lv)
	ValleyLife.QE("valley_villains._word_ctx", _qt)
	return _qr


func _word_ctx_q153(lv: Node) -> Dictionary:
	var slot := int(lv.get(&"local_slot"))
	var law := ValleyLaw.of(lv.get(&"session"))
	return {"funds": _purse(lv), "wares": law.stolen_goods(slot).size() if law != null else 0,
		"hunted": law != null and not law.open_charges(slot).is_empty(), "busy": law != null and law.serving(slot)}


func _ears(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_ears_q153(lv)
	ValleyLife.QE("valley_villains._ears", _qt)


func _ears_q153(lv: Node) -> void:
	var r := _roll(lv)
	var slot := int(lv.get(&"local_slot"))
	if r == null or AwayTown.is_away(lv) or not VillainEars.has_ear(r, slot) or String(_ctx.get("spot", "")) == "word":
		return
	var s: Object = lv.get(&"session")
	var now := int(s.get(&"chronicle").call(&"get_tick"))
	var e := VillainEars.step(r, slot, now, _word_ctx(lv))
	if e.is_empty():
		return
	if int(e.get("keeper", 0)) != 0:
		_keeper(lv, int(e["keeper"]), 0, int(e["fine"]))
	if String(e["what"]) != "word":
		return
	var w := VillainEars.word(r, slot)
	var text := VillainRoll.word("word.%s.%s.notice" % [String(w["role"]), String(w["stage"])], _word_args(lv, r, w))
	var sid := int(s.get(&"active_settlement_id"))
	var nf: Object = s.get(&"notice_feed")
	if nf != null and nf.has_method(&"push_presented"):
		nf.call(&"push_presented", slot, WORD_NOTICE_KEY, WORD_NOTICE, {"text": text, "settlement_id": sid, "tick": now, "importance": 0.95, "player_caused": true})
	var ql: Object = s.get(&"quest_log")
	if ql != null:
		ql.call(&"record_rumor", slot, {"rumor_id": "villain_word_%s_%d" % [String(w["vid"]), now], "settlement_id": sid, "tick": now, "text": text})


## Which words a messenger opens with: by the crime and how it was heard of, else the stage's plain ones.
static func _body_of(w: Dictionary, base: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _body_of_q153(w, base)
	ValleyLife.QE("valley_villains._body_of", _qt)
	return _qr


static func _body_of_q153(w: Dictionary, base: String) -> String:
	for k: String in ["%s_%s" % [String(w.get("kind", "")).to_lower(), String(w.get("route", ""))], String(w.get("kind", "")).to_lower(), String(w.get("route", ""))]:
		if not VillainRoll.word("%s.body.%s" % [base, k]).begins_with("word."):
			return k
	return "any"


func _word_args(lv: Node, r: VillainRoll, w: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _word_args_q153(lv, r, w)
	ValleyLife.QE("valley_villains._word_args", _qt)
	return _qr


func _word_args_q153(lv: Node, r: VillainRoll, w: Dictionary) -> Dictionary:
	var a := args_of(lv, r, String(w.get("vid", "")))
	var foe := r.live_of("outlaw")
	a.merge({"keeper": String(w.get("keeper_name", "")), "taken": VoiceWords.money(int(w.get("taken", 0))), "fine": VoiceWords.money(VillainEars.fine_of(w)),
		"days": VoiceWords.count(VillainEars.JOB_DAYS, "day"), "cost": VoiceWords.money(VillainEars.RETAINER_CP), "foe": String((r.villains.get(foe, {}) as Dictionary).get("name", "")),
		"foe_band": VillainRoll.word("kinds.%s.band" % String((r.villains.get(foe, {}) as Dictionary).get("kind", "bandit_chief")))}, true)
	return a


## The words of something already answered: the people in it by the names they had.
func _past_args(lv: Node, r: VillainRoll, t: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _past_args_q153(lv, r, t)
	ValleyLife.QE("valley_villains._past_args", _qt)
	return _qr


func _past_args_q153(lv: Node, r: VillainRoll, t: Dictionary) -> Dictionary:
	var a := args_of(lv, r, String(t.get("vid", "")))
	var foe: Dictionary = r.villains.get(String(t.get("foe", "")), {})
	a.merge({"keeper": String(t.get("keeper_name", "")), "cost": VoiceWords.money(int(t.get("cost", 0))), "foe": String(foe.get("name", "")),
		"foe_band": VillainRoll.word("kinds.%s.band" % String(foe.get("kind", "bandit_chief")))}, true)
	return a


## The robbed keeper's side of it: a better or worse opinion of the slot's player, a fine out of their till.
func _keeper(lv: Node, keeper: int, opinion: int, fine: int) -> void:
	var _qt := ValleyLife.QB()
	_keeper_q153(lv, keeper, opinion, fine)
	ValleyLife.QE("valley_villains._keeper", _qt)


func _keeper_q153(lv: Node, keeper: int, opinion: int, fine: int) -> void:
	var dl: Variant = lv.get(&"session").get(&"deeds")
	var store: Object = (dl as ValleyDeeds).store if dl is ValleyDeeds else null
	if store == null or not (store.get(&"persons") as Dictionary).has(keeper):
		return
	var pid := (dl as ValleyDeeds).join_slot(int(lv.get(&"local_slot")))
	if opinion != 0:
		store.call(&"nudge_rel", keeper, pid, opinion, 10)
	if fine > 0:
		var p: Dictionary = store.get(&"persons")[keeper]
		p["wealth"] = maxi(0, int(p["wealth"]) - fine * PeopleEnums.FX_ONE)
		store.call(&"_touch", "persons", keeper)


## The slot answers the messenger: VillainEars decides, the purse, the pack, the law and the Chronicle follow.
func _answer(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _answer_q153(lv, id)
	ValleyLife.QE("valley_villains._answer", _qt)
	return _qr


func _answer_q153(lv: Node, id: String) -> Dictionary:
	var r := _roll(lv)
	var slot := int(lv.get(&"local_slot"))
	var s: Object = lv.get(&"session")
	var out := VillainEars.answer(r, slot, id, int(s.get(&"chronicle").call(&"get_tick")), _word_ctx(lv))
	if not bool(out["ok"]):
		return out
	var w: Dictionary = out["word"]
	var law := ValleyLaw.of(s)
	if bool(out.get("wares", false)) and law != null:
		var led := law.ledger(slot)
		led.take_goods(slot, ValleyLaw.GOODS_ID, led.goods_count(slot, ValleyLaw.GOODS_ID, "", 1), "", 1)
	if int(out.get("pay", 0)) != 0:
		_purse_move(lv, int(out["pay"]))
	if int(out.get("keeper_opinion", 0)) != 0 or int(out.get("keeper_fine", 0)) != 0:
		_keeper(lv, int(w["keeper"]), int(out.get("keeper_opinion", 0)), int(out.get("keeper_fine", 0)))
	if bool(out.get("hood", false)) and law != null:
		law._st(slot)["disguise_owned"] = true
		law.put_on_disguise(slot)
	if out.has("crime"):
		var c: Dictionary = out["crime"]
		ValleyCausalRipples._record_trial_crime(s, slot, {"deed_kind": String(c["kind"]), "subtype": String(c["subtype"]),
			"bounty_delta": int(c["bounty"]), "confidence": 255, "traced": true, "witness_ids": []})
	for act: Array in [["accuse", DK_ACCUSE], ["recruit", DK_RECRUIT]]:
		if out.has(act[0]):
			_deed(lv, int(act[1]), int((r.villains[String(out[act[0]])] as Dictionary).get("person", 0)))
	out["text"] = VillainRoll.word("word.%s.done" % String(out["key"]), _word_args(lv, r, w).merged({"cost": VoiceWords.money(int(out["cost"]))}, true))
	return out


## ValleyTalk._decorate: whoever the player talks to may bring up how he answered, from the next day on.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_decorate_q153(talk, out, npc, opening)
	ValleyLife.QE("valley_villains.talk_decorate", _qt)
	return _qr


static func talk_decorate_q153(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var lv: Node = talk.get(&"host") as Node
	var self_o := ValleyLife.of(lv).provider(NAME) as ValleyVillains if lv != null and opening else null
	if self_o == null or bool(out.get("closed", false)) or AwayTown.is_away(lv):
		return out
	var r := _roll(lv)
	if r == null:
		return out
	var t := VillainEars.say(r, int(lv.get(&"local_slot")), npc, int(lv.get(&"session").get(&"chronicle").call(&"get_tick")) / VillainRoll.TICKS_PER_DAY)
	if not t.is_empty():
		var lines: Array = out.get("lines", [])
		lines.append({"who": npc, "text": VillainRoll.word("word.%s.%s" % [String(t["key"]), "talk_keeper" if bool(t["mine"]) else "talk"], self_o._past_args(lv, r, t)), "kind": "villain_word"})
		out["lines"] = lines
	return out


# ------------------------------------------------------------------ the cards

func _purse(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _purse_q153(lv)
	ValleyLife.QE("valley_villains._purse", _qt)
	return _qr


func _purse_q153(lv: Node) -> int:
	var mn := ValleyManor.of(lv.get(&"session"))
	return mn.purse_of(int(lv.get(&"local_slot"))) if mn != null else -1


func _purse_move(lv: Node, delta: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _purse_move_q153(lv, delta)
	ValleyLife.QE("valley_villains._purse_move", _qt)
	return _qr


func _purse_move_q153(lv: Node, delta: int) -> bool:
	var mn := ValleyManor.of(lv.get(&"session"))
	return mn.purse_move(int(lv.get(&"local_slot")), delta) if mn != null else false


func _choice(id: String, text: String, hint := "", enabled := true, harm := false) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _choice_q153(id, text, hint, enabled, harm)
	ValleyLife.QE("valley_villains._choice", _qt)
	return _qr


func _choice_q153(id: String, text: String, hint := "", enabled := true, harm := false) -> Dictionary:
	return {"id": id, "text": text, "hint": hint, "enabled": enabled, "harm": harm}


func _board_ids(r: VillainRoll) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = _board_ids_q153(r)
	ValleyLife.QE("valley_villains._board_ids", _qt)
	return _qr


func _board_ids_q153(r: VillainRoll) -> Array[String]:
	var ids: Array[String] = []
	for id: String in r.order:
		var st := String((r.villains[id] as Dictionary).get("state", ""))
		if st in VillainRoll.ACTIVE_STATES or st == "captured":
			ids.append(id)
	return ids


func card_spec(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_spec_q153(lv)
	ValleyLife.QE("valley_villains.card_spec", _qt)
	return _qr


func card_spec_q153(lv: Node) -> Dictionary:
	var r := _roll(lv)
	var slot := int(lv.get(&"local_slot"))
	var spot := String(_ctx.get("spot", ""))
	var vid := String(_ctx.get("vid", ""))
	if spot == "board":
		var ids := _board_ids(r)
		if ids.is_empty():
			return {"title": VillainRoll.word("board.title"), "subtitle": VillainRoll.word("board.subtitle", {"home": _names_home}), "body": VillainRoll.word("board.empty"),
				"choices": [_choice("close", VillainRoll.word("board.leave"))]}
		var cap_id := r.captive(slot)
		if cap_id != "" and cap_id in ids:
			vid = cap_id
		else:
			vid = ids[int(_ctx.get("board_i", 0)) % ids.size()]
		_ctx["vid"] = vid
	var a := args_of(lv, r, vid)
	var v: Dictionary = r.villains.get(vid, {})
	var facts: Array = [{"k": VillainRoll.word("facts.kind"), "v": String(a["title"])}, {"k": VillainRoll.word("facts.goal"), "v": String(a["goal"])},
		{"k": VillainRoll.word("facts.band"), "v": "%d" % int(a["followers"])}, {"k": VillainRoll.word("facts.state"), "v": String(a["state"])},
		{"k": VillainRoll.word("facts.rival"), "v": String(a["rival"])}, {"k": VillainRoll.word("facts.grudge"), "v": "%d" % int(ceil(r.grudge(slot, vid)))},
		{"k": VillainRoll.word("facts.evidence"), "v": "%d" % r.evidence(slot, vid)}, {"k": VillainRoll.word("facts.money"), "v": "%d" % _purse(lv)}]
	var choices: Array = []
	var title := ""
	var sub := ""
	var body := ""
	match spot:
		"board":
			title = VillainRoll.word("board.title")
			sub = VillainRoll.word("board.subtitle", {"home": _names_home})
			body = VillainRoll.word("board.body", a)
			if r.captive(slot) == vid and String(v.get("state", "")) == "captured":
				var ca := a.duplicate()
				ca["cost"] = VillainRoll.BOUNTY_CP
				choices.append(_choice("board:handover", VillainRoll.word("board.handover", ca), VillainRoll.word("board.handover_hint", ca)))
				ca["cost"] = VillainRoll.RANSOM_CP
				choices.append(_choice("board:ransom", VillainRoll.word("board.ransom", ca), VillainRoll.word("board.ransom_hint", ca)))
			elif VillainRoll.role_slot_of(String(v.get("kind", ""))) != "tyrant":
				var has_ev := r.evidence(slot, vid) > 0 and not bool(v.get("exposed", false))
				choices.append(_choice("board:expose", VillainRoll.word("board.expose" if has_ev else "board.expose_none", a),
					VillainRoll.word("board.expose_hint", a), has_ev))
				var ba := a.duplicate()
				ba["cost"] = VillainRoll.BOUNTY_CP
				choices.append(_choice("board:bounty", VillainRoll.word("board.bounty", ba), VillainRoll.word("board.bounty_hint", ba)))
			if _board_ids(r).size() > 1:
				choices.append(_choice("board:next", VillainRoll.word("board.next")))
			choices.append(_choice("close", VillainRoll.word("board.leave")))
		"lair":
			title = VillainRoll.word("hold.title", a)
			sub = VillainRoll.word("hold.subtitle", a)
			body = VillainRoll.word("hold.body", a)
			var past := VillainEars.between(r, slot, vid)
			if not past.is_empty():
				var side := "memory" if String(past["vid"]) == vid else "memory_foe"
				var mem := VillainRoll.word("word.%s.%s" % [String(past["key"]), side], _past_args(lv, r, past))
				if not mem.begins_with("word."):
					body += " " + mem
			var pa := a.duplicate()
			pa["cost"] = VillainRoll.PAY_CP
			choices.append(_choice("lair:talk", VillainRoll.word("hold.talk", a), VillainRoll.word("hold.talk_hint", a)))
			choices.append(_choice("lair:pay", VillainRoll.word("hold.pay", pa), VillainRoll.word("hold.pay_hint", pa), _purse(lv) >= VillainRoll.PAY_CP))
			if r.joined(slot, vid):
				choices.append(_choice("lair:leave_band", VillainRoll.word("hold.leave_band", a), VillainRoll.word("hold.leave_band_hint", a)))
			else:
				choices.append(_choice("lair:join", VillainRoll.word("hold.join", a), VillainRoll.word("hold.join_hint", a), true, true))
			var weak := r.power(vid) < VillainRoll.SEIZE_AT
			choices.append(_choice("lair:seize", VillainRoll.word("hold.seize" if weak else "hold.seize_strong", a), VillainRoll.word("hold.seize_hint", a), weak and r.captive(slot) == "", true))
			var foe := r.rival_of(vid)
			if foe != "" and r.evidence(slot, foe) > 0:        # only one who knows something has something to tell
				var fa := a.merged({"foe": String((r.villains[foe] as Dictionary)["name"])})
				choices.append(_choice("lair:incite", VillainRoll.word("hold.incite", fa), VillainRoll.word("hold.incite_hint", fa)))
			if String(v.get("kind", "")) != "monopolist":      # he sits among his clerks in a town with a watch: no duel at a counter
				choices.append(_choice("lair:fight", VillainRoll.word("hold.fight", a), VillainRoll.word("hold.fight_hint"), true, true))
			choices.append(_choice("close", VillainRoll.word("hold.leave")))
		"patrol":
			title = VillainRoll.word("patrol.title", a)
			var ta := a.duplicate()
			ta["cost"] = VillainRoll.LEVY_CP
			sub = VillainRoll.word("patrol.subtitle", ta)
			body = VillainRoll.word("patrol.body", ta)
			facts = [facts[3], facts[5], facts[7], {"k": VillainRoll.word("facts.fear"), "v": "%d%%" % int(round(r.fear_of(int(v.get("home", 0))) * 100.0))}]
			if r.levy_paid(slot, r.day):
				body = VillainRoll.word("patrol.paid", a)
			else:
				choices.append(_choice("patrol:pay", VillainRoll.word("patrol.pay", ta), VillainRoll.word("patrol.pay_hint", ta), _purse(lv) >= VillainRoll.LEVY_CP))
				choices.append(_choice("patrol:refuse", VillainRoll.word("patrol.refuse", ta), VillainRoll.word("patrol.refuse_hint", ta), true, true))
			choices.append(_choice("close", VillainRoll.word("patrol.leave")))
		"contact":
			title = VillainRoll.word("resistance.title", a)
			var ra := a.duplicate()
			ra["cost"] = VillainRoll.GIVE_CP
			var have := float(v.get("support", 0.0))
			ra["support"] = VillainRoll.word("resistance.share." + ("none" if have < 0.02 else "little" if have < 0.2 else "third" if have < 0.42 else "half" if have < 0.6 else "most" if have < 0.95 else "all"))
			ra["odds"] = "%d%%" % int(round(r.rise_odds(vid) * 100.0))
			sub = VillainRoll.word("resistance.subtitle", ra)
			body = VillainRoll.word("resistance.body", ra)
			facts.append({"k": VillainRoll.word("facts.support"), "v": String(ra["support"])})
			choices.append(_choice("contact:hear", VillainRoll.word("resistance.hear", ra), VillainRoll.word("resistance.hear_hint", ra)))
			choices.append(_choice("contact:give", VillainRoll.word("resistance.give", ra), VillainRoll.word("resistance.give_hint", ra), _purse(lv) >= VillainRoll.GIVE_CP))
			if _plot_option(lv) != "":
				choices.append(_choice("contact:plot", VillainRoll.word("resistance.rise_plot", ra), VillainRoll.word("resistance.rise_hint", ra)))
			choices.append(_choice("contact:rise", VillainRoll.word("resistance.rise", ra), VillainRoll.word("resistance.rise_hint", ra), r.evidence(slot, vid) > 0))
			choices.append(_choice("close", VillainRoll.word("resistance.leave")))
		"word":
			var w := VillainEars.word(r, slot)
			var wa := _word_args(lv, r, w)
			var base := "word.%s.%s" % [String(w.get("role", "")), String(w.get("stage", ""))]
			title = VillainRoll.word("word.%s.title" % String(w.get("role", "")))
			sub = VillainRoll.word("word.%s.subtitle" % String(w.get("role", "")), wa)
			body = VillainRoll.word("%s.body.%s" % [base, _body_of(w, base)], wa)
			facts = [facts[5], {"k": VillainRoll.word("facts.money"), "v": VoiceWords.money(maxi(0, _purse(lv)))}]
			for c: Dictionary in VillainEars.choices(r, slot, _word_ctx(lv)):
				var ca := wa.merged({"cost": VoiceWords.money(int(c["cost"]))}, true)
				var cp := "%s.choices.%s" % [base, String(c["id"])]
				var hint := "hint" if bool(c["enabled"]) or VillainRoll.word(cp + ".hint_no").begins_with("word.") else "hint_no"
				choices.append(_choice("word:" + String(c["id"]), VillainRoll.word(cp + ".text", ca), VillainRoll.word("%s.%s" % [cp, hint], ca), bool(c["enabled"])))
			choices.append(_choice("close", VillainRoll.word("word.leave")))
	var spec := {"title": title, "subtitle": sub, "body": body, "facts": facts, "choices": choices, "show_hints": true, "realm_material": "forge_iron"}  # theme-lint: ok (UI skin id)
	if String(last_result.get("text", "")) != "" and String(last_result.get("spot", "")) == spot:
		spec["notice"] = {"title": "", "text": String(last_result["text"])}
	return spec


func _present(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_present_q153(lv)
	ValleyLife.QE("valley_villains._present", _qt)


func _present_q153(lv: Node) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "VillainsCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	_card.present(card_spec(lv))
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _close(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_close_q153(lv)
	ValleyLife.QE("valley_villains._close", _qt)


func _close_q153(lv: Node) -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_ctx = {}
	if lv != null and lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", false)


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q153()
	ValleyLife.QE("valley_villains._on_card_dismissed", _qt)


func _on_card_dismissed_q153() -> void:
	_ctx = {}


func _on_card_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q153(id)
	ValleyLife.QE("valley_villains._on_card_choice", _qt)


func _on_card_choice_q153(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv == null:
		return
	choose(lv, id)


## One card choice for the local slot (the card's buttons call this). Returns the act's result.
func choose(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q153(lv, id)
	ValleyLife.QE("valley_villains.choose", _qt)
	return _qr


func choose_q153(lv: Node, id: String) -> Dictionary:
	var r := _roll(lv)
	var slot := int(lv.get(&"local_slot"))
	var vid := String(_ctx.get("vid", ""))
	var spot := String(_ctx.get("spot", ""))
	var a := args_of(lv, r, vid)
	var v: Dictionary = r.villains.get(vid, {})
	var person := int(v.get("person", 0))
	var res := {"ok": true, "spot": spot, "choice": id, "text": ""}
	if id == "lair:fight" and String(v.get("kind", "")) == "monopolist":
		return {"ok": false, "why": "bad_choice", "spot": spot, "text": ""}
	match id:
		"close":
			last_result = {}
			_close(lv)
			return res
		"board:next":
			_ctx["board_i"] = int(_ctx.get("board_i", 0)) + 1
		"board:expose":
			res.merge(r.act(slot, vid, "expose"), true)
			if bool(res["ok"]):
				_deed(lv, DK_ACCUSE, person)
				res["text"] = VillainRoll.word("notices.exposed", a)
		"board:bounty":
			res.merge(r.act(slot, vid, "bounty"), true)
			_pin(lv, vid)
			res["text"] = VillainRoll.word("board.bounty_hint", a.merged({"cost": VillainRoll.BOUNTY_CP}))
		"board:handover":
			res.merge(r.act(slot, vid, "handover"), true)
			if bool(res["ok"]):
				_purse_move(lv, VillainRoll.BOUNTY_CP)
				_deed(lv, DK_ACCUSE, person)
				res["text"] = VillainRoll.word("notices.fallen", a)
		"board:ransom":
			res.merge(r.act(slot, vid, "ransom"), true)
			if bool(res["ok"]):
				_purse_move(lv, VillainRoll.RANSOM_CP)
				_deed(lv, DK_FREE, person)
				res["text"] = VillainRoll.word("notices.ransomed", a)
		"lair:talk":
			res.merge(r.act(slot, vid, "talk"), true)
			res["text"] = VillainRoll.word("hold.talk_result", a)
		"lair:pay":
			if not _purse_move(lv, -VillainRoll.PAY_CP):
				res = {"ok": false, "why": "funds", "spot": spot, "text": ""}
			else:
				res.merge(r.act(slot, vid, "pay"), true)
				_deed(lv, DK_BRIBE, person)
				res["text"] = VillainRoll.word("hold.pay_result", a.merged({"cost": VillainRoll.PAY_CP}))
		"lair:join":
			res.merge(r.act(slot, vid, "join"), true)
			if bool(res["ok"]):
				_deed(lv, DK_RECRUIT, person)
				res["bounty"] = ValleyCausalRipples._record_trial_crime(lv.get(&"session"), slot, {"deed_kind": "Theft", "subtype": "outlaw_band",
					"bounty_delta": 120, "confidence": 200, "traced": true, "witness_ids": []})
				res["text"] = VillainRoll.word("hold.join_result", a)
		"lair:leave_band":
			res.merge(r.act(slot, vid, "leave"), true)
			res["text"] = VillainRoll.word("hold.leave_result", a)
		"lair:incite":
			var foe := r.rival_of(vid)
			res.merge(r.act(slot, vid, "incite"), true)
			if bool(res["ok"]):
				res["text"] = VillainRoll.word("hold.incite_result", a.merged({"foe": String((r.villains[foe] as Dictionary)["name"])}))
		"lair:seize":
			res.merge(r.act(slot, vid, "seize"), true)
			if bool(res["ok"]):
				_deed(lv, DK_IMPRISON, person)
				res["text"] = VillainRoll.word("hold.seize_result", a)
		"lair:fight":
			res["fight"] = start_fight(lv, vid)
			res["text"] = VillainRoll.word("hold.fight_result", a)
			last_result = res
			_close(lv)
			return res
		"patrol:pay":
			if not _purse_move(lv, -VillainRoll.LEVY_CP):
				res = {"ok": false, "why": "funds", "spot": spot, "text": ""}
			else:
				res.merge(r.act(slot, vid, "levy"), true)
				res["text"] = VillainRoll.word("patrol.pay_result", a.merged({"cost": VillainRoll.LEVY_CP}))
		"patrol:refuse":
			res.merge(r.act(slot, vid, "refuse"), true)
			res["text"] = VillainRoll.word("patrol.refuse_result", a)
		"contact:hear":
			res.merge(r.act(slot, vid, "hear"), true)
			res["text"] = VillainRoll.word("resistance.hear_result", a)
		"contact:give":
			if not _purse_move(lv, -VillainRoll.GIVE_CP):
				res = {"ok": false, "why": "funds", "spot": spot, "text": ""}
			else:
				res.merge(r.act(slot, vid, "give"), true)
				res["text"] = VillainRoll.word("resistance.give_result", a.merged({"cost": VillainRoll.GIVE_CP}))
		"contact:plot":
			res.merge(_plot(lv, vid), true)
		"contact:rise":
			res.merge(rise(lv, vid), true)
		_ when spot == "word" and id.begins_with("word:"):
			res.merge(_answer(lv, id.trim_prefix("word:")), true)
			if String(res.get("why", "")) == "bad_choice":
				return res
		_:
			return {"ok": false, "why": "bad_choice", "spot": spot, "text": ""}   # a forged id: refused, nothing moves
	last_result = res
	if _card != null and is_instance_valid(_card) and not _ctx.is_empty():
		var still := spot == "board" or (r.is_active(vid) and not (spot == "word" and VillainEars.word(r, slot).is_empty()))
		if still:
			_present(lv)
		else:
			_card.present({"title": VillainRoll.word("word.%s.title" % VillainEars.role_of(r, vid)) if spot == "word" else String(a.get("name", "")), "body": String(res.get("text", "")),
				"choices": [_choice("close", VillainRoll.word("hold.leave"))]})
	sync(lv)
	return res


## The abstract rising against a tyrant (no court levers bound): odds and keyed draw from VillainRoll; the
## Chronicle records the town's defeat of the ruler's men as a deed; a failure puts a price on the slot's head.
func rise(lv: Node, vid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rise_q153(lv, vid)
	ValleyLife.QE("valley_villains.rise", _qt)
	return _qr


func rise_q153(lv: Node, vid: String) -> Dictionary:
	var r := _roll(lv)
	var slot := int(lv.get(&"local_slot"))
	if r.evidence(slot, vid) <= 0:
		return {"ok": false, "why": "no_evidence"}
	var a := args_of(lv, r, vid)
	var won := r.rise_draw(int(lv.get(&"session").get(&"world_seed")), vid, slot, r.day)
	var res := r.act(slot, vid, "rise", {"won": won})
	res["won"] = won
	res["odds"] = r.rise_odds(vid)
	if won:
		_deed(lv, DK_DEFEAT, int((r.villains[vid] as Dictionary).get("person", 0)))
		res["text"] = VillainRoll.word("resistance.rise_won", a)
	else:
		res["bounty"] = ValleyCausalRipples._record_trial_crime(lv.get(&"session"), slot, {"deed_kind": "Assault", "subtype": "rising",
			"bounty_delta": 300, "confidence": 255, "traced": true, "witness_ids": []})
		res["text"] = VillainRoll.word("resistance.rise_lost", a)
	return res


## Session R's lever (PlotDesk, origin/claude/cloud-r-plot) when this build has it: the first open plot act among
## revolt, strike, join, start. "" when the desk or its Chronicle binding is absent.
func _plot_option(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _plot_option_q153(lv)
	ValleyLife.QE("valley_villains._plot_option", _qt)
	return _qr


func _plot_option_q153(lv: Node) -> String:
	var s: Object = lv.get(&"session")
	if s == null or not s.has_method(&"plot_desk"):
		return ""
	var desk: Object = s.call(&"plot_desk")
	if desk == null or not desk.has_method(&"options"):
		return ""
	var open := {}
	for o: Variant in desk.call(&"options", int(lv.get(&"local_slot"))):
		if o is Dictionary and bool((o as Dictionary).get("enabled", false)):
			open[String((o as Dictionary).get("id", ""))] = true
	for want: String in ["revolt", "strike", "join", "start"]:
		if open.has(want):
			return want
	return ""


func _plot(lv: Node, vid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _plot_q153(lv, vid)
	ValleyLife.QE("valley_villains._plot", _qt)
	return _qr


func _plot_q153(lv: Node, vid: String) -> Dictionary:
	var opt := _plot_option(lv)
	if opt == "":
		return {"ok": false, "why": "no_plot"}
	var out: Dictionary = lv.get(&"session").call(&"plot_desk").call(&"issue", int(lv.get(&"local_slot")), opt)
	var r := _roll(lv)
	if String(out.get("outcome", "")) in ["coup", "revolt"]:
		r.act(int(lv.get(&"local_slot")), vid, "rise", {"won": true})
	return {"ok": bool(out.get("ok", false)), "plot": out, "text": String(out.get("text", ""))}


# ------------------------------------------------------------------ deeds and pins

## Records an act in the Chronicle (submit_deed by numeric kind, the slot's next client seq from QuestDirector).
func _deed(lv: Node, kind: int, target: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _deed_q153(lv, kind, target)
	ValleyLife.QE("valley_villains._deed", _qt)
	return _qr


func _deed_q153(lv: Node, kind: int, target: int) -> bool:
	var s: Object = lv.get(&"session")
	var ch: Object = s.get(&"chronicle") if s != null else null
	if ch == null:
		return false
	var slot := int(lv.get(&"local_slot"))
	var actor := 0
	var last := 0
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot:
			actor = int(row.get("person", 0))
			last = int(row.get("last_client_seq", 0))
	if actor == 0:
		return false
	var qd: Object = s.get(&"quest_director")
	var seq := int(qd.call(&"_next_seq_for_slot", ch, slot, s.get(&"quest_log"))) if qd != null and qd.has_method(&"_next_seq_for_slot") else last + 1
	var ok := bool(ch.call(&"submit_deed", {"slot": slot, "bubble_seq": seq, "agent": actor, "kind": kind, "targets": [target],
		"place": int(s.get(&"active_settlement_id")), "witnesses": [actor], "magnitude": 1.0}))
	deeds_sent.append({"kind": kind, "target": target, "ok": ok})
	return ok


func _pin(lv: Node, vid: String) -> void:
	var _qt := ValleyLife.QB()
	_pin_q153(lv, vid)
	ValleyLife.QE("valley_villains._pin", _qt)


func _pin_q153(lv: Node, vid: String) -> void:
	var s: Object = lv.get(&"session")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	var r := _roll(lv)
	if not (surf is Object) or r == null:
		return
	var at := haunt_of(r, vid)
	(surf as Object).call(&"submit", int(lv.get(&"local_slot")), &"add_map_pin", {pos = at, label = String((r.villains[vid] as Dictionary).get("name", "")), confidence = 80})
	(surf as Object).call(&"flush")


# ------------------------------------------------------------------ the fight at the lair

func fight_id() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = fight_id_q153()
	ValleyLife.QE("valley_villains.fight_id", _qt)
	return _qr


func fight_id_q153() -> String:
	return String(_fight.get("fid", ""))


## Puts the chief on the ground before the player as a real fighter (the camp bandits' body, brain and collider).
func start_fight(lv: Node, vid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = start_fight_q153(lv, vid)
	ValleyLife.QE("valley_villains.start_fight", _qt)
	return _qr


func start_fight_q153(lv: Node, vid: String) -> Dictionary:
	var enc: Object = lv.get(&"combat_encounters")
	var r := _roll(lv)
	if enc == null or not is_instance_valid(enc) or r == null or not r.is_active(vid):
		return {}
	var v: Dictionary = r.villains[vid]
	var player: Node3D = lv.get(&"player_actor") as Node3D
	var haunt := haunt_of(r, vid)
	var from := player.global_position if player != null else haunt
	var dir := Vector3(haunt.x - from.x, 0.0, haunt.z - from.z)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	var at := from + dir * 2.4
	var world: Object = lv.get(&"world")
	if world != null and world.get(&"landscape") != null:
		at.y = float(world.get(&"landscape").call(&"ground_y_at", at.x, at.z))
	var fid := "villain_chief_%s" % vid
	var spec := {"id": fid, "display_name": String(v.get("name", "")), "kind": "chief", "faction": "villain_" + vid, "role": &"bandit",
		"gear_kit": &"outlaw", "archetype": "falchion", "material_tier": "iron", "shield_kind": "", "armor_type": "leather",  # theme-lint: ok (combat spec keys and material tier ids)
		"armor_dr": 0.12, "impact_material": "flesh", "hp": CHIEF_HP, "poise": 30.0, "attack_damage": CHIEF_DAMAGE, "attack_poise": 14.0,  # theme-lint: ok (combat spec keys)
		"windup_sec": 0.5, "active_sec": 0.15, "recover_sec": 0.55, "guard_break": false, "move_speed": 3.0, "hostile": true,
		"pos": at, "patrol_points": [at], "person_seed": int(v.get("person", 1)) % 1000003, "loot_index": 0, "with_trail": false,
		"side": "b", "brain_id": "bandit_cleaver"}
	var f: Dictionary = enc.call(&"spawn_battle_fighter", spec)
	if f.is_empty():
		return {}
	f["aggro"] = true
	f["state"] = "chase"
	_fight = {"vid": vid, "fid": fid, "slot": int(lv.get(&"local_slot"))}
	_sync_truce(lv)                                # a challenge is no parley: the camp may come
	return {"fid": fid, "pos": at}


func _watch_fight(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_watch_fight_q153(lv)
	ValleyLife.QE("valley_villains._watch_fight", _qt)


func _watch_fight_q153(lv: Node) -> void:
	if _fight.is_empty():
		return
	var enc: Object = lv.get(&"combat_encounters")
	if enc == null or not is_instance_valid(enc):
		_fight = {}
		return
	var st: Dictionary = enc.call(&"get_target_status", String(_fight["fid"]))
	if st.is_empty():
		_fight = {}
		return
	if not bool(st.get("alive", true)):
		on_chief_slain(lv)


## The chief fell in the fight: DEED_KILL_BANDIT_CAPTAIN through QuestDirector (the Chronicle person dies), the
## villain is slain, the band scatters.
func on_chief_slain(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = on_chief_slain_q153(lv)
	ValleyLife.QE("valley_villains.on_chief_slain", _qt)
	return _qr


func on_chief_slain_q153(lv: Node) -> Dictionary:
	var vid := String(_fight.get("vid", ""))
	var slot := int(_fight.get("slot", int(lv.get(&"local_slot"))))
	_fight = {}
	var r := _roll(lv)
	if r == null or not r.villains.has(vid):
		return {}
	var s: Object = lv.get(&"session")
	var person := int((r.villains[vid] as Dictionary).get("person", 0))
	var res: Dictionary = {}
	var qd: Object = s.get(&"quest_director")
	if qd != null:
		res = qd.call(&"deed_kill_bandit_captain", s.get(&"chronicle"), slot, int(s.get(&"active_settlement_id")), person, s.get(&"quest_log"))
	deeds_sent.append({"kind": 1, "subkind": 5, "target": person, "ok": bool(res.get("ok", false))})
	r.act(slot, vid, "slain")
	last_result = {"ok": true, "spot": "lair", "choice": "slain", "deed": res, "text": VillainRoll.word("notices.slain", args_of(lv, r, vid).merged({"by": VillainRoll.word("notices.by_you")}))}
	sync(lv)
	return last_result


# ------------------------------------------------------------------ bodies (visuals on only)

func _sync_bodies(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_sync_bodies_q153(lv)
	ValleyLife.QE("valley_villains._sync_bodies", _qt)


func _sync_bodies_q153(lv: Node) -> void:
	var enc: Object = lv.get(&"combat_encounters")
	if not StandIns.shown() or enc == null or not is_instance_valid(enc) or not bool(enc.get(&"visuals_built")):
		return
	var sig := ""
	var sp := spots(lv)
	for s: Dictionary in sp:
		sig += "%s:%s|" % [String(s["spot"]), String(s["vid"])]
	if sig == _body_sig and _bodies != null and is_instance_valid(_bodies):
		return
	_body_sig = sig
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	var si := StandIns.make(lv, "VillainBodies%d" % (Time.get_ticks_msec() % 100000))
	_bodies = si
	var world: Object = lv.get(&"world")
	var r := _roll(lv)
	for s: Dictionary in sp:
		var at := StandIns.low_ground(world, s["at"])
		var v: Dictionary = r.villains.get(String(s["vid"]), {}) if r != null else {}
		var sd := int(v.get("person", 0)) % 1000003
		match String(s["spot"]):
			"board":
				si.prop("wanted_post", StandIns.low_ground(world, at, 0.7), StandIns.yaw_to(at, Vector3(at.x, 0.0, at.z + 10.0)), true)
			"lair":
				var lk: Dictionary = (VillainRoll.words().get("looks", {}) as Dictionary).get("cult" if String(v.get("kind", "")).begins_with("cult") else ("monopolist" if String(v.get("kind", "")) == "monopolist" else "band"), {})
				var face := StandIns.yaw_to(at, Vector3(0.0, 0.0, 60.0) if at.z > 0.0 else Vector3.ZERO)
				var fwd := Vector3(sin(face), 0.0, cos(face))
				var side := Vector3(fwd.z, 0.0, -fwd.x)
				si.person("chief_" + String(s["vid"]), (lk.get("chief", {}) as Dictionary).merged({"person_seed": sd, "lineage_seed": sd / 3, "sex": "m"}), at, face, &"idle_look", StringName(String(lk.get("chief_holds", ""))))
				var holds: Array = lk.get("follower_holds", ["", ""])
				for k: int in 2:                                # two of the band behind, in what light they have
					var sg := -1.0 if k == 0 else 1.0
					si.person("band_%s_%d" % [String(s["vid"]), k], lk.get("follower", {}), StandIns.low_ground(world, at + side * (sg * 2.1) - fwd * 1.5),
						face - sg * 0.25, &"idle_look", StringName(String(holds[k])))
				si.prop(String(lk.get("stands", "")), StandIns.low_ground(world, at - fwd * float(lk.get("stands_back_m", 3.0)) - side * 0.4, 0.8), face)
			"patrol":
				for i in 3:
					var p := StandIns.low_ground(world, at + Vector3(0.7 * float(i), 0.0, -1.6 * float(i)))
					si.person("patrol_%d" % i, {"role": &"guard", "gear_kit": &"sergeant" if i == 0 else &"watch"}, p, StandIns.yaw_to(p, Vector3(0.0, 0.0, -5.0)), &"idle_look", &"" if i == 0 else &"spear")
			"word":
				var ww: Dictionary = ((VillainRoll.words().get("looks", {}) as Dictionary).get("word", {}) as Dictionary).get(VillainEars.role_of(r, String(s["vid"])), {})
				si.person("word_" + String(s["vid"]), ww.get("who", {}), at, StandIns.yaw_to(at, WANTED_POS), &"idle_look", StringName(String(ww.get("holds", ""))))
			"contact":
				si.person("contact", {"role": &"commoner", "wealth": &"poor", "sex": &"f"}, at, StandIns.yaw_to(at, Vector3(at.x + 6.0, 0.0, at.z - 3.0)), &"idle_look", &"basket")


# ------------------------------------------------------------------ the encounter contract

func encounter_hooks(lv: Node, _pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = encounter_hooks_q153(lv, _pos)
	ValleyLife.QE("valley_villains.encounter_hooks", _qt)
	return _qr


func encounter_hooks_q153(lv: Node, _pos: Vector3) -> Array:
	var r := _roll(lv)
	return r.hooks(int(lv.get(&"local_slot"))) if r != null else []


func on_encounter_outcome(lv: Node, hook: Dictionary, choice: String, outcome: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	on_encounter_outcome_q153(lv, hook, choice, outcome)
	ValleyLife.QE("valley_villains.on_encounter_outcome", _qt)


func on_encounter_outcome_q153(lv: Node, hook: Dictionary, choice: String, outcome: Dictionary) -> void:
	var r := _roll(lv)
	if r == null or String(hook.get("source", "")) != NAME:
		return
	r.on_outcome(int(outcome.get("slot", int(lv.get(&"local_slot")))), String(hook.get("ref", "")), choice, outcome)
