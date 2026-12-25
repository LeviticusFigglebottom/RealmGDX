class_name ValleyCompanionLife
extends RefCounted
## B2 companions in the walked valley (cloud X, docs/cloud/x/companions.md). A ValleyLife provider: the
## CompanionParty catalog's people stand somewhere real in town (the training yard, the square, the Flagon's door,
## the granary), the interact key asks them to join, they set terms and refuse with a reason. Audit 1 item 7: each is
## earned a different way (a price, a deed done in the world, a lesson at the drill ring, a conversation with a choice,
## standing; only Maren asks nothing but clean hands); the card shows the terms and keeps "join" shut, with the reason,
## until they are met, and CompanionParty.recruit_gate holds every other way to recruit (the Realm Ledger) to the same
## rule; who joins is mustered into the war band (ValleyWarBand's bodies follow, fight and fall) and the
## CompanionParty member and the band member share one id. E on a follower opens their card: talk, a weapon to carry,
## the band's order, camp for the night, parting ways.
##
## No AI of its own: following and fighting are ValleyWarBand's; approval is CompanionParty.apply_deed (the valley's
## deeds come here through ValleyDeeds.deed_recorded; the Chronicle's signature deeds are judged by
## ValleySession.perform_deed already). Every reaction CompanionParty writes to its banter log is spoken here: a bark
## over the speaker's head and a toast naming them. A walk-out leaves the band and the body walks away; a death in
## the field is CompanionParty.resolve_companion_defeat (ValleyWarBand._member_fell) and the others grieve.
## Camp: evening or night, outdoors, the party rests by a fire the player sets; the valley's own clock runs to first
## light (ValleyOrientation.sleep_until_morning), CompanionParty.trigger_camp_banter speaks, and approval is nudged
## by CompanionParty.camp_rest (bounded: +3, never past 50, once a night).
## Words are data (data/progression/companion_life.json). Per player slot: everything reads lv.local_slot; the
## deed handler judges the deed's own slot. Nothing here draws a random number.
## What they say (docs/cloud/x/VOICE.md): each companion's own pools ("lines": joined, good, cruel, camp, rain, night,
## fight, road), chosen by what just happened (taken on, a deed and its nature, a fight), the camp, the weather, the
## hour and their mood, through the session's LineMemory, so the player does not hear one line twice in a day.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const DATA := "progression/companion_life.json"
const NODE_NAME := "ValleyCompanionLife"
const ASK_REACH_M := 2.4
const CARD_REACH_M := 2.4
const OFFER_RADIUS_M := 6.0
const SYNC_S := 0.5
const POSE_RADIUS_M := 25.0
const HOMEWARD_M := 15.0
const LEAVE_WALK_S := 12.0
const LEAVE_SPEED := 1.7
const FIRE_S := 25.0
const CAMP_NUDGE := 3
const CAMP_CEILING := 50
const CAMP_FROM_MIN := 18 * 60
const CAMP_TO_MIN := 5 * 60
## A loyal companion's perk is felt while they stand within this of the player.
const BOND_REACH_M := 12.0
const REF_SWING := 20.0
const DMG_MIN_MULT := 0.75
const DMG_MAX_MULT := 1.4
const QUALITY_MULT := {"crude": 0.9, "common": 1.0, "fine": 1.08, "masterwork": 1.15}
## A crime of the slot's own on record (clean_hands terms).
const CRIME_KINDS := ["Theft", "Arson", "Vandalism", "Assault", "Pickpocket", "Poison", "Betray", "Desecrate", "Poach", "LockPicked", "Wound"]  # l10n: ok (kinds of deeds, as the Chronicle files them)
const CRIME_CHRONICLE := ["burn_granary", "raid_caravan"]
## ValleyDeeds kinds -> CompanionParty deed kinds (aliases with their own trait formula, else "deed.<Kind>").
const DEED_MAP := {
	"Theft": "steal", "Pickpocket": "steal", "Gift": "help_poor", "Spared": "spare_foe", "Rescue": "defend_town",
	"Heal": "heal_wounded", "Extinguish": "extinguish_fire", "Bribe": "bribe", "Arson": "deed.Arson",
	"Vandalism": "deed.Vandalism", "Desecrate": "desecrate_shrine", "Consecrate": "consecrate_shrine",
	"Build": "civic_service", "Repair": "deed.Repair", "Mediate": "mediate_feud", "Betray": "betray_ally",
	"Assault": "deed.Assault", "Poison": "deed.Poison",
}
## Chronicle deeds ValleySession.perform_deed already put through CompanionParty.apply_deed.
const CHRONICLE_JUDGED := ["burn_granary", "raid_caravan", "escort_caravan"]
## What just happened stays the subject of talk this many game minutes (taken on, a deed, a fight).
const SITUATION_MIN := 90
## A deed's nature, judged as a kind and honest soul would (CompanionParty's own judgement): good or cruel.
const NATURE_JUDGE := {"kind": 100, "honest": 100}

var doc: Dictionary = {}
## Every line this put out: {slot, cid, name, kind, line}. Tests read it; the player hears it.
var spoken: Array = []
var last_result: Dictionary = {}
var last_camp: Dictionary = {}
var last_gear: Dictionary = {}

var _lv: Node = null
var _root: Node3D = null
var _cand: Dictionary = {}          # companion_id -> EncounterActor standing at its place
var _leaving: Array = []            # [{actor, t, dir}]
var _fire: Node3D = null
var _fire_t := 0.0
var _cursor := -1
var _cp_bound: Object = null
var _deeds_bound: Object = null
var _known: Dictionary = {}         # companion_id -> {name, gear} of the band's companions last seen
var _sync_t := 0.0
var _card: InteractionCardPresenter = null
var _card_ctx: Dictionary = {}
var _melee: Dictionary = {}         # weapon id -> combat/weapons.json melee row
var _style: RigStyle = null
var _recent: Dictionary = {}         # slot -> {kind: good|cruel|fight, tick, cid ("" = all of them)}
var _joined: Dictionary = {}         # slot -> {companion_id: tick taken on}
var _moment: Dictionary = {}         # slot -> the last moment's weather and hour tags (a change is remarked on)
var _combat_bound: Object = null
var _own_memory: LineMemory = null   # without a session (a scene test): a memory of this provider's own
var friends := ValleyFriends.new()            # residents asked along (x/valley_friends.gd)
var heart := ValleyCompanionHeart.new()      # what they ask of him, and what they hold against him (x/valley_companion_heart.gd)
var _heart_t := 0.0
var _asking := ""                   # the companion being asked in person now (CompanionParty.recruit_gate lets them in)


func _init() -> void:
	var zzt := Time.get_ticks_usec()
	friends._life = weakref(self)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _init:102")
	heart._life = weakref(self)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _init:103")
	var raw: Variant = DataRoot.load_json(DATA)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _init:104")
	doc = raw if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _init:105")
	var w: Variant = DataRoot.load_json("combat/weapons.json")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _init:106")
	if w is Dictionary and (w as Dictionary).get("melee") is Array:
		for r_v: Variant in (w as Dictionary)["melee"]:
			if r_v is Dictionary:
				_melee[String((r_v as Dictionary).get("id", ""))] = r_v


# ------------------------------------------------------------------ wiring

func _session(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _session:116")
	return s as Object if s != null and is_instance_valid(s) else null


func party(lv: Node) -> CompanionParty:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd party:121")
	var pr: Variant = s.get(&"progression") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd party:122")
	return (pr as Object).get(&"companion_party") as CompanionParty if pr != null else null


func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null else 0


func _band(lv: Node) -> WarBand:
	var zzt := Time.get_ticks_usec()
	return ValleyWarBand.of(lv).band() if lv != null else null


func _root_of(lv: Node) -> Node3D:
	var zzt := Time.get_ticks_usec()
	if _root != null and is_instance_valid(_root) and _root.get_parent() == lv:
		return _root
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _root_of:136")
	_root = lv.get_node_or_null(NODE_NAME) as Node3D
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _root_of:137")
	if _root == null:
		_root = Node3D.new()
		_root.name = NODE_NAME
		lv.add_child(_root)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _root_of:141")
	_cand.clear()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _root_of:142")
	return _root


func _line(path: String, fallback := "") -> String:
	var zzt := Time.get_ticks_usec()
	var cur: Variant = doc
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _line:147")
	for k: String in path.split("."):
		if not (cur is Dictionary) or not (cur as Dictionary).has(k):
			return fallback
		cur = (cur as Dictionary)[k]
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _line:151")
	return String(cur) if cur is String else fallback


## How a companion is dressed (companion_life.json "look": NpcAssembler.look_for's fields); {} for anyone else. The
## war band dresses them the same once they walk with the player.
static func look_of(cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _looks.is_empty():
		var d: Variant = DataRoot.load_json(DATA)
		for k: Variant in ((d as Dictionary).get("candidates", {}) as Dictionary) if d is Dictionary else {}:
			# One face from the first meeting on: the seed is the companion's own id, waiting or walking with you.
			var sd := absi(String(k).hash()) % 1000003
			_looks[String(k)] = (((d as Dictionary)["candidates"] as Dictionary)[k] as Dictionary).get("look", {}).merged({"person_seed": sd, "lineage_seed": sd / 3 + 1})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd look_of:163")
	return _looks.get(cid, {})


static var _looks: Dictionary = {}


func _cand_def(cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ((doc.get("candidates", {}) as Dictionary).get(cid, {}) as Dictionary)


func _ground(lv: Node, x: float, z: float, fallback := 0.0) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Variant = lv.get(&"world") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _ground:175")
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _ground:177")
	return fallback


## Where `cid` waits to be asked (on the ground), or Vector3.INF when the valley has no such place.
func place_of(lv: Node, cid: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var d := _cand_def(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd place_of:183")
	if d.is_empty():
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd place_of:185")
	var base := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd place_of:186")
	match String(d.get("place", "")):
		"yard":
			var w: Variant = lv.get(&"world")
			base = ValleyWarBand.YARD_FALLBACK
			if w != null and is_instance_valid(w) and (w as Object).has_method(&"get_combat_anchors"):
				var ty: Dictionary = ((w as Object).call(&"get_combat_anchors") as Dictionary).get("village_training_yard", {})
				if ty.get("center") is Vector3:
					base = ty["center"]
		"square":
			base = ValleyDeeds.NOTICE_BOARD_POS
		"granary":
			base = ValleyDeeds.GRANARY_POS
		"flagon":
			var e := FlagonDoor.of(lv).entry()
			if e.get("door") is Vector3:
				base = e["door"]
				# At the Flagon the offset is [sideways, outward] from the door, so whoever waits there stands beside
				# the door and never on the step where E rests at the inn (FlagonDoor.rest_point).
				var od: Variant = e.get("out_dir", null)
				if od is Vector3 and Vector2((od as Vector3).x, (od as Vector3).z).length() > 0.01:
					var out := Vector2((od as Vector3).x, (od as Vector3).z).normalized()
					var side := Vector2(-out.y, out.x)
					var fo: Array = d.get("offset", [0.0, 0.0])
					var w2 := side * float(fo[0]) + out * float(fo[1])
					var pf := Vector3(base.x + w2.x, 0.0, base.z + w2.y)
					pf.y = _ground(lv, pf.x, pf.z, base.y)
					return pf
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd place_of:213")
	if not base.is_finite():
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd place_of:215")
	var off: Array = d.get("offset", [0.0, 0.0])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd place_of:216")
	var p := Vector3(base.x + float(off[0]), 0.0, base.z + float(off[1]))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd place_of:217")
	p.y = _ground(lv, p.x, p.z, base.y)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd place_of:218")
	return p


func _waiting(cp: CompanionParty, slot: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _waiting:223")
	if cp == null or not cp.has_slot(slot) or AwayTown.is_away(_lv):   # cloud Y: they wait in the home town
		return out
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _waiting:225")
	var dep := cp.get_departed(slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _waiting:226")
	var ids: Array = (doc.get("candidates", {}) as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _waiting:227")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _waiting:228")
	for id_v: Variant in ids:
		var cid := String(id_v)
		if not cp.catalog.has(cid) or not cp.get_companion(slot, cid).is_empty():
			continue
		if dep.has(cid) and String((dep[cid] as Dictionary).get("status", "")) in ["walked_out", "dead"] and heart.met(cp, slot, cid).is_empty():
			continue
		out.append(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _waiting:235")
	return out


# ------------------------------------------------------------------ the ValleyLife contract

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_candidates:242")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_candidates:243")
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_candidates:244")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_candidates:245")
	if cp == null or bool(lv.get(&"_in_dungeon")):
		return out
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_candidates:247")
	for cid: String in _cand:
		var a := _cand[cid] as EncounterActor
		if a == null or not is_instance_valid(a):
			continue
		var ap := a.global_position
		if Vector2(ap.x - pos.x, ap.z - pos.z).length() <= OFFER_RADIUS_M:
			out.append({"id": "comp:ask:" + cid, "pos": Vector3(ap.x, pos.y, ap.z), "reach": ASK_REACH_M, "fixed": false,
				"what": "ask", "cid": cid})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_candidates:255")
	if ValleyBandView.foes_engaged(lv, slot):         # lane N review (item 9): no follower offers E while enemies fight you
		return out
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_candidates:257")
	var wb := ValleyWarBand.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_candidates:258")
	for m: Dictionary in cp.get_party(slot):
		var cid := String(m["companion_id"])
		var bd := wb.body_of(slot, cid)
		var a := bd.get("actor") as EncounterActor
		if a == null or not is_instance_valid(a) or a.dead or float(bd.get("corpse_t", -1.0)) > 0.0:
			continue
		var ap := a.global_position
		if Vector2(ap.x - pos.x, ap.z - pos.z).length() <= OFFER_RADIUS_M:
			out.append({"id": "comp:card:" + cid, "pos": Vector3(ap.x, pos.y, ap.z), "reach": CARD_REACH_M, "fixed": false,
				"what": "card", "cid": cid})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_candidates:268")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_prompt:273")
	var cid := String(t.get("cid", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_prompt:274")
	var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid)) if cp != null else cid
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_prompt:275")
	if String(t.get("what", "")) == "ask":
		if not heart.met(cp, _slot(lv), cid).is_empty():
			return "[@interact] " + ScreenWords.put(_line("prompts.card", ScreenWords.w("valley.companion_life.speak_with_s")), [nm])
		return "[@interact] " + ScreenWords.put(_line("prompts.ask", ScreenWords.w("valley.companion_life.ask_s_to_join_you")), [nm])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd interact_prompt:279")
	return "[@interact] " + ScreenWords.put(_line("prompts.card", ScreenWords.w("valley.companion_life.speak_with_s")), [nm])


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd use_interact_target:284")
	var cid := String(t.get("cid", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd use_interact_target:285")
	if cid == "" or party(lv) == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd use_interact_target:287")
	if String(t.get("what", "")) == "ask":
		open_recruit_card(lv, cid)
	else:
		open_companion_card(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd use_interact_target:291")
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:296")
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:297")
	if cp == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:299")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:300")
	if cp != _cp_bound:
		# A new journey or a load: the log already said what it said; speak only what comes after.
		_cp_bound = cp
		cp.recruit_gate = _gate
		_cursor = cp.banter_count(slot)
		_known.clear()
		_refresh_known(lv, cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:307")
	_bind_deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:308")
	_bind_combat(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:309")
	_remark_on_moment(lv, cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:310")
	if _cursor < 0:
		_cursor = cp.banter_count(slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:312")
	if cp.banter_count(slot) > _cursor:
		var fresh := cp.banter_since(slot, _cursor)
		_cursor += fresh.size()
		for e: Dictionary in fresh:
			_voice(lv, slot, e)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:317")
	_heart_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:318")
	if _heart_t <= 0.0:
		_heart_t = ValleyCompanionHeart.TICK_S
		friends.tick(lv, cp, slot)
		heart.tick(lv, cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:322")
	_reconcile_departures(lv, cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:323")
	_refresh_known(lv, cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:324")
	_tick_leaving(lv, dt)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:325")
	_tick_fire(dt)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:326")
	_sync_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:327")
	if _sync_t <= 0.0:
		_sync_t = SYNC_S
		_sync_candidates(lv, cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd on_valley_tick:330")
	_pose_candidates(lv, dt)


# ------------------------------------------------------------------ the people waiting to be asked

func _sync_candidates(lv: Node, cp: CompanionParty, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var root := _root_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _sync_candidates:337")
	var want := {}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _sync_candidates:338")
	if not bool(lv.get(&"_in_dungeon")):
		for cid: String in _waiting(cp, slot):
			want[cid] = true
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _sync_candidates:341")
	var pc := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _sync_candidates:342")
	for cid: String in want.keys():
		# Cloud X A42: one with a house in the town sleeps in it; he does not go from beside the player who speaks to him.
		var stands := _cand.get(cid) as EncounterActor
		if ValleyHomes.sleeps_at_home(lv, cid) and (stands == null or not is_instance_valid(stands) or pc == null or stands.global_position.distance_to(pc.global_position) > HOMEWARD_M):
			want.erase(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _sync_candidates:347")
	for cid: String in _cand.keys():
		var a := _cand[cid] as EncounterActor
		if not want.has(cid) or a == null or not is_instance_valid(a):
			if a != null and is_instance_valid(a):
				a.queue_free()
			_cand.erase(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _sync_candidates:353")
	for cid: String in want:
		var at := place_of(lv, cid)
		if _cand.has(cid) or not at.is_finite():
			if _cand.has(cid) and at.is_finite():
				var a := _cand[cid] as EncounterActor
				if Vector2(a.global_position.x - at.x, a.global_position.z - at.z).length() > 0.5 or absf(a.global_position.y - at.y) > 0.02:
					a.place(at, a.rotation.y)            # a load or travel rebuilt the ground under them
			continue
		var a := _make_body(root, cp, slot, cid, at)
		if a != null:
			_cand[cid] = a


func _make_body(root: Node3D, cp: CompanionParty, slot: int, cid: String, at: Vector3) -> EncounterActor:
	var zzt := Time.get_ticks_usec()
	var tpl: Dictionary = cp.catalog.get(cid, {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:368")
	if tpl.is_empty():
		return null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:370")
	if _style == null:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:372")
	var kit := WarBandData.companion_kit(String(tpl.get("weapon_family", "")))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:373")
	var seed_i := absi(int(tpl.get("person_id", 0)) % 1000003)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:374")
	var look: NpcLook = NpcAssembler.look_for({
		"person_seed": seed_i, "lineage_seed": seed_i / 3, "culture": &"hearthfolk", "role": &"guard",
		"wealth": &"common", "age_band": &"adult",
	}.merged(look_of(cid), true), {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:378")
	var a := EncounterActor.new()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:379")
	a.name = "Waiting_%d_%s" % [slot, cid]
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:380")
	a.encounter_id = "waiting:" + cid
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:381")
	root.add_child(a)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:382")
	a.setup_fighter(NpcAssembler.build_rig_desc(look), _style, String(kit.get("archetype", "arming_sword")),
		String(kit.get("tier", "steel")), String(kit.get("shield", "")), AiData.key_id("companion_wait:%d:%s" % [slot, cid]))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:384")
	a.collision_layer = 0
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:385")
	a.set_meta(&"companion_id", cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:386")
	var face: Vector3 = FlagonDoor.of(_lv).entry().get("door", Vector3.ZERO) if String(_cand_def(cid).get("place", "")) == "flagon" else Vector3.ZERO
	# By the inn they look out over the forecourt, not at the wall.
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:388")
	var yaw := atan2(face.x - at.x, face.z - at.z)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:389")
	if face != Vector3.ZERO:
		var od: Vector3 = FlagonDoor.of(_lv).entry().get("out_dir", at - face)
		yaw = atan2(od.x, od.z)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:392")
	a.place(at, yaw)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:393")
	a.at_peace(true, true)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:394")
	a.encounter_tick(0.016)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _make_body:395")
	return a


var _pose_due := {}                    # companion id -> seconds since the last pose
var _pose_seen := {}                   # companion id -> whether the eye could see him at the last look


func _pose_candidates(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var cam: Camera3D = lv.get_viewport().get_camera_3d() if lv.is_inside_tree() else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _pose_candidates:404")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _pose_candidates:405")
	var pp: Vector3 = (pa as Node3D).global_position if pa != null and is_instance_valid(pa) else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _pose_candidates:406")
	for cid: String in _cand:
		var a := _cand[cid] as EncounterActor
		if a == null or not is_instance_valid(a):
			continue
		var far := Vector2(a.global_position.x - pp.x, a.global_position.z - pp.z).length()
		if far > POSE_RADIUS_M:
			continue
		# Posed as often as every body that stands in the square (ValleyResidents.pose_step), and seldom while the eye cannot see him.
		var due := float(_pose_due.get(cid, 0.0)) + dt
		_pose_due[cid] = due
		# "Seen" reaches well past the picture's edge (78 degrees off its middle), and whoever comes into it is posed in that same frame:
		# the eye that turns to him finds him as he should stand.
		var to := a.global_position + Vector3.UP - cam.global_position if cam != null else Vector3.ZERO
		var shown := cam == null or to.length() < 4.0 or to.normalized().dot(-cam.global_basis.z) > 0.2
		var came := shown and not bool(_pose_seen.get(cid, false))
		_pose_seen[cid] = shown
		if not came and due < (ValleyResidents.pose_step(far, false) if shown else ValleyResidents.OVERLOOKED_S):
			continue
		_pose_due[cid] = 0.0
		a.targets = []
		a.move_speed_now = 0.0
		a.at_peace(true)                                 # at ease: nobody waits for work with a bare blade
		a.encounter_tick(due)


func candidate_body(cid: String) -> EncounterActor:
	var zzt := Time.get_ticks_usec()
	var a: Variant = _cand.get(cid, null)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd candidate_body:433")
	return a as EncounterActor if a != null and is_instance_valid(a) else null


# ------------------------------------------------------------------ recruiting

func _terms_text(cid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var tx := _line("candidates.%s.terms_text" % cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _terms_text:440")
	return tx if tx != "" else _line("card.terms_none", ScreenWords.w("valley.companion_life.none_ask"))


func _terms(cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _cand_def(cid).get("terms", {})


## Whether `slot`'s player has met `cid`'s terms other than the price (paid when they join): {ok, error, why}. error:
## clean_hands | lesson | deed | talk | min_standing; why is the reason in words, for the card.
func terms_status(lv: Node, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd terms_status:451")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd terms_status:452")
	var t := _terms(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd terms_status:453")
	var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid)) if cp != null else cid
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd terms_status:454")
	if bool(t.get("clean_hands", false)) and has_crime(lv, slot):
		return {"ok": false, "error": "clean_hands", "why": _line("refusals.clean_hands") % [nm, _line("refusals.clean_hands_line")]}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd terms_status:456")
	if int(t.get("lesson", 0)) > 0 and lessons_taken(lv, slot) < int(t["lesson"]):
		return {"ok": false, "error": "lesson", "why": _line("candidates.%s.unmet" % [cid])}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd terms_status:458")
	if (t.has("deed") or bool(t.get("talk", false))) and (cp == null or cp.terms_earned(slot, cid) == ""):
		return {"ok": false, "error": "deed" if t.has("deed") else "talk", "why": _line("candidates.%s.unmet" % [cid])}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd terms_status:460")
	var need := int(t.get("min_standing", 0))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd terms_status:461")
	if need > 0 and standing(lv, slot) < need:
		return {"ok": false, "error": "min_standing", "why": _line("refusals.min_standing") % [nm, standing(lv, slot), need]}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd terms_status:463")
	return {"ok": true, "error": "", "why": ""}


func lessons_taken(lv: Node, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lessons_taken:468")
	var l := ValleySkillLessons.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lessons_taken:469")
	return l.taken(slot) if l != null else 0


## CompanionParty.recruit_gate: a companion who waits in town joins only when asked in person (try_recruit, which
## checks the terms and takes the price) and never by another door.
func _gate(slot: int, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if (_cand_def(cid).is_empty() and not ValleyFriends.is_resident(cid)) or (_asking == cid and slot == _slot(_lv)):
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _gate:477")
	return {"ok": false, "error": "ask_in_person"}


func _purse(lv: Node, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _purse:482")
	var sf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _purse:483")
	if sf == null or not bool((sf as Object).call(&"has_player", slot)):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _purse:485")
	var pu: Variant = s.get(&"purse")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _purse:486")
	if pu != null:
		(pu as Object).call(&"reconcile", slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _purse:488")
	return int((sf as Object).call(&"coin_of", slot))


## The one purse (as ValleyWarBand's hire): ValleySurfaces is debited, then every mirror and the player's Person.
func _debit(lv: Node, slot: int, cp_amt: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _debit:494")
	var sf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _debit:495")
	if cp_amt <= 0:
		return true
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _debit:497")
	if sf == null or _purse(lv, slot) < cp_amt:
		return false
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _debit:499")
	(sf as Object).call(&"credit_coin", slot, -cp_amt)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _debit:500")
	var pu: Variant = s.get(&"purse")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _debit:501")
	if pu != null:
		(pu as Object).call(&"reconcile", slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _debit:503")
	var dl: Variant = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _debit:504")
	if dl != null and (dl as Object).has_method(&"reconcile_purse"):
		(dl as Object).call(&"reconcile_purse", slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _debit:506")
	return true


## A crime of the slot's own on record: a ValleyDeeds crime it committed, or a Chronicle arson/raid.
func has_crime(lv: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd has_crime:512")
	if s == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd has_crime:514")
	var dl: Variant = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd has_crime:515")
	if dl != null:
		for r_v: Variant in ((dl as Object).get(&"log") as Array):
			var r: Dictionary = r_v
			if int(r.get("slot", -1)) == slot and String(r.get("kind", "")) in CRIME_KINDS:
				return true
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd has_crime:520")
	var dh: Variant = s.get(&"deed_history")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd has_crime:521")
	if dh is Array:
		for h_v: Variant in (dh as Array):
			if int((h_v as Dictionary).get("player_slot", -1)) == slot and String((h_v as Dictionary).get("deed", "")) in CRIME_CHRONICLE:
				return true
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd has_crime:525")
	return false


func standing(lv: Node, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd standing:530")
	if s == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd standing:532")
	var rv := ValleyRankVerbs.of(s)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd standing:533")
	return int(rv.rep(slot).get("standing", 0)) if rv != null else 0


## Asks `cid` to join `slot`'s player. {ok, error, line}: error is party_full | walked_out | dead | clean_hands |
## min_standing | price | the model's own error.
func try_recruit(lv: Node, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:540")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:541")
	var tpl: Dictionary = cp.catalog.get(cid, {}) if cp != null else {}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:542")
	var nm := String(tpl.get("name", cid))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:543")
	var r := _recruit_check(lv, cp, slot, cid, nm)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:544")
	if bool(r.get("ok", false)):
		var price := int((_cand_def(cid).get("terms", {}) as Dictionary).get("price_cp", 0))
		var s := _session(lv)
		_asking = cid
		var res: Dictionary = s.call(&"submit_sim_command", slot, &"recruit_companion", {"companion_id": cid})
		_asking = ""
		if not bool(res.get("ok", false)):
			var err := String(res.get("error", "refused"))
			r = {"ok": false, "error": err, "line": _refusal_for(err, nm, cp, slot)}
		elif not _debit(lv, slot, price):
			s.call(&"submit_sim_command", slot, &"dismiss_companion", {"companion_id": cid})
			r = {"ok": false, "error": "price", "line": _line("refusals.price") % [nm, price, _purse(lv, slot)]}
		else:
			r = {"ok": true, "error": "", "line": _line("candidates.%s.accept" % [cid], ScreenWords.w("valley.companion_life.joins_you", {"nm": nm})), "paid": price}
			_join_band(lv, cp, slot, cid, nm)
			if not _joined.has(slot):
				_joined[slot] = {}
			(_joined[slot] as Dictionary)[cid] = _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:562")
	r["companion_id"] = cid
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:563")
	r["name"] = nm
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:564")
	last_result = r
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:565")
	_say(lv, slot, cid, nm, "recruit" if bool(r["ok"]) else "refusal", String(r.get("line", "")), candidate_body(cid))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:566")
	if bool(r["ok"]):
		# Taken on: one line of their own over their head (no second notice); talk opens after a deed (audit 1 item 7).
		var said := companion_line(lv, cid, "joined", true)
		if said != "":
			_bark_only(lv, slot, cid, nm, "joined", said)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd try_recruit:571")
	return r


## A line said aloud over `cid`'s head and kept in `spoken`, without a notice on the HUD.
func _bark_only(lv: Node, slot: int, cid: String, nm: String, kind: String, said: String) -> void:
	var zzt := Time.get_ticks_usec()
	spoken.append({"slot": slot, "cid": cid, "name": nm, "kind": kind, "line": _line("reaction_toast", "%s: \"%s\"") % [nm, said]})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bark_only:577")
	if slot != _slot(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bark_only:579")
	var a := _body_actor(lv, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bark_only:580")
	if a == null:
		a = candidate_body(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bark_only:582")
	if a != null and is_instance_valid(a) and a.is_inside_tree():
		BarkLabel.spawn(a.get_parent(), a.global_position + Vector3(0.0, a.figure_height, 0.0), said, 3.0, 30, a.actor_id)
		WorldSound.utter(a, {"key": cid, "sex": String(look_of(cid).get("sex", "")), "node": weakref(a)}, said, a.global_position + Vector3.UP * 1.55)   # cloud AU


func _refusal_for(err: String, nm: String, cp: CompanionParty, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	match err:
		"party_full":
			return _line("refusals.party_full") % [nm, cp.get_party(slot).size()]
		"companion_walked_out_refuses_rejoin":
			return _line("refusals.walked_out") % nm
		"companion_dead_cannot_rejoin":
			return _line("refusals.dead")
		"ask_in_person":
			return _line("refusals.ask_in_person") % nm
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _refusal_for:597")
	return ScreenWords.w("valley.companion_life.will_not_join_you", {"nm": nm, "err": err.replace("_", " ")})


func _recruit_check(lv: Node, cp: CompanionParty, slot: int, cid: String, nm: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cp == null or not cp.has_slot(slot) or not cp.catalog.has(cid):
		return {"ok": false, "error": "unknown", "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:603")
	var dep := cp.get_departed(slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:604")
	var st := String((dep.get(cid, {}) as Dictionary).get("status", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:605")
	if st == "walked_out":
		return {"ok": false, "error": "walked_out", "line": _line("refusals.walked_out") % nm}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:607")
	if st == "dead":
		return {"ok": false, "error": "dead", "line": _line("refusals.dead")}
	# The party's cap first: CompanionParty.companion_cap (player.companion_cap), the model's own count.
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:610")
	if cp.get_party(slot).size() >= cp.companion_cap:
		return {"ok": false, "error": "party_full", "line": _line("refusals.party_full") % [nm, cp.get_party(slot).size()]}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:612")
	var t: Dictionary = _cand_def(cid).get("terms", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:613")
	var ts := terms_status(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:614")
	if not bool(ts["ok"]):
		return {"ok": false, "error": String(ts["error"]), "line": String(ts["why"])}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:616")
	var price := int(t.get("price_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:617")
	if price > 0 and _purse(lv, slot) < price:
		return {"ok": false, "error": "price", "line": _line("refusals.price") % [nm, price, _purse(lv, slot)]}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _recruit_check:619")
	return {"ok": true}


## The new companion steps into the war band where they stood (WarBand muster: band member id == companion id).
func _join_band(lv: Node, cp: CompanionParty, slot: int, cid: String, nm: String) -> void:
	var zzt := Time.get_ticks_usec()
	var wb := ValleyWarBand.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:625")
	var at := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:626")
	var yaw := 0.0
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:627")
	var a := candidate_body(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:628")
	if a != null:
		at = a.global_position
		yaw = a.rotation.y
		a.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:632")
	_cand.erase(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:633")
	wb.muster_companions(slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:634")
	var b := wb.band()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:635")
	if b == null or b.member(slot, cid).is_empty():
		_say(lv, slot, cid, nm, "band_full", _line("refusals.band_full") % nm, null)
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:638")
	if at.is_finite():
		wb.spawn_member_at(slot, cid, at, yaw)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _join_band:640")
	_known[cid] = {"name": nm, "gear": ""}


func open_recruit_card(lv: Node, cid: String, notice: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:645")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:646")
	var tpl: Dictionary = cp.catalog.get(cid, {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:647")
	var nm := String(tpl.get("name", cid))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:648")
	var price := int((_cand_def(cid).get("terms", {}) as Dictionary).get("price_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:649")
	var join_txt := (_line("card.join_paid") % [price, nm]) if price > 0 else (_line("card.join") % nm)
	# Join is open, and first, only when the terms are met; else it is last and shut, with the reason as its hint.
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:651")
	var chk := _recruit_check(lv, cp, slot, cid, nm)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:652")
	var join := {"id": "join", "text": join_txt, "hint": "" if bool(chk.get("ok", false)) else String(chk.get("line", "")),
		"enabled": bool(chk.get("ok", false))}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:654")
	var leave := {"id": "leave", "text": _line("card.leave", ScreenWords.w("valley.land.leave")), "hint": "", "enabled": true}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:655")
	var choices: Array = [join, leave] if bool(join["enabled"]) else [leave, join]
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:656")
	if not heart.met(cp, slot, cid).is_empty():          # they turned on him: that comes first (ValleyCompanionHeart)
		var rows := heart.met_rows(lv, cid)
		rows.append(leave)
		_present(lv, {"what": "met", "cid": cid}, {"title": nm, "subtitle": sentence(String(tpl.get("quirk", ""))), "body": heart.met_greeting(lv, cid),
			"facts": [{"k": ScreenWords.w("valley.companion_life.purse"), "v": VoiceWords.money(_purse(lv, slot))}], "notice": notice, "choices": rows, "show_hints": true, "realm_material": "manuscript"})
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:662")
	var tk: Dictionary = _cand_def(cid).get("talk", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:663")
	if not tk.is_empty() and cp.terms_earned(slot, cid) == "":
		choices.insert(0 if not bool(join["enabled"]) else 1, {"id": "hear", "text": String(tk.get("choice", ScreenWords.w("valley.companion_life.talk"))), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_recruit_card:665")
	_present(lv, {"what": "recruit", "cid": cid}, {
		"title": nm, "subtitle": sentence(String(tpl.get("quirk", ""))),
		"body": _line("candidates.%s.ask" % [cid], ""),
		"facts": [{"k": ScreenWords.w("valley.companion_life.your_party"), "v": "%d of %d" % [cp.get_party(slot).size(), cp.companion_cap]},
			{"k": ScreenWords.w("valley.companion_life.terms"), "v": _terms_text(cid)}, {"k": ScreenWords.w("valley.companion_life.purse"), "v": VoiceWords.money(_purse(lv, slot))}],
		"notice": notice,
		"choices": choices,
		"show_hints": true, "realm_material": "manuscript"})


## A conversation with a choice (a candidate's "talk" terms): their question and the answers; one earns them.
func open_talk_card(lv: Node, cid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_talk_card:678")
	var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_talk_card:679")
	var tk: Dictionary = _cand_def(cid).get("talk", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_talk_card:680")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_talk_card:681")
	for a_v: Variant in tk.get("answers", []):
		var a: Dictionary = a_v
		choices.append({"id": "answer:" + String(a.get("id", "")), "text": String(a.get("text", "")), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_talk_card:684")
	choices.append({"id": "leave", "text": _line("card.leave", ScreenWords.w("valley.land.leave")), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_talk_card:685")
	_present(lv, {"what": "talk", "cid": cid}, {"title": _line("card.answer_title", "%s") % nm, "subtitle": "",
		"body": String(tk.get("question", "")), "facts": [], "notice": {}, "choices": choices, "show_hints": true,
		"realm_material": "manuscript"})


## The player's answer `aid` to `cid`'s question: the right one earns them (CompanionParty.earn_terms); they say so.
func answer_talk(lv: Node, cid: String, aid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd answer_talk:693")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd answer_talk:694")
	var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd answer_talk:695")
	for a_v: Variant in (_cand_def(cid).get("talk", {}) as Dictionary).get("answers", []):
		var a: Dictionary = a_v
		if String(a.get("id", "")) != aid:
			continue
		var earn := bool(a.get("earn", false))
		if earn:
			cp.earn_terms(slot, cid, "talk:" + aid)
		_say(lv, slot, cid, nm, "answer", String(a.get("line", "")), candidate_body(cid))
		return {"ok": true, "earned": earn, "line": String(a.get("line", ""))}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd answer_talk:704")
	return {"ok": false, "earned": false, "line": ""}


# ------------------------------------------------------------------ the companion's card

func _member(lv: Node, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _member:711")
	return cp.get_companion(_slot(lv), cid) if cp != null else {}


func open_companion_card(lv: Node, cid: String, notice: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	var m := _member(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:716")
	if m.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:718")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:719")
	var gear: Dictionary = m.get("gear", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:720")
	var bm := _band(lv).member(slot, cid) if _band(lv) != null else {}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:721")
	var perk: Dictionary = m.get("loyalty_perk", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:722")
	var bond := "bond_locked"
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:723")
	if bool(m.get("loyalty_perk_active", false)) or bool(perk.get("at_once", false)):
		bond = "bond_felt" if beside(ValleyWarBand.of(lv), slot, cid) else "bond_away"
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:725")
	var camp := camp_check(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:726")
	var facts: Array = [
		{"k": ScreenWords.w("valley.companion_life.approval"), "v": "%d (%s)" % [int(m["approval"]), String(m["tier"])]},
		{"k": ScreenWords.w("valley.companion_life.weapon"), "v": String(gear.get("name", "")) if not gear.is_empty() else ScreenWords.w("valley.companion_life.their_own", {"weapon_family": String(bm.get("archetype", m.get("weapon_family", ""))).replace("_", " ")})},
		{"k": ScreenWords.w("valley.companion_life.order"), "v": String(m.get("current_order", "follow")).replace("_", " ")},
		{"k": _line("card.bond", ScreenWords.w("valley.companion_life.bond")), "v": _line("card." + bond, "%s") % String(perk.get("name", ""))},
		{"k": _line("card.bond_gives", ScreenWords.w("valley.companion_life.what_it_gives")), "v": String(perk.get("desc", ""))},
	]
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:733")
	var tick_ch: Variant = _session(lv).get(&"chronicle") if _session(lv) != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:734")
	var falls := WarBand.falls_today(bm, int((tick_ch as Object).call(&"get_tick"))) if tick_ch != null else 0
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:735")
	if falls > 0:
		facts.append({"k": _line("card.wounds", ""), "v": _line("card.wounds_%d" % mini(falls, 2), "")})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:737")
	var hist: Array = m.get("reaction_history", [])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:738")
	if not hist.is_empty():
		var last: Dictionary = hist.back()
		var dn := String(_line("deed_names." + cp_canon(lv, String(last["deed_kind"])), _line("deed_names.other", ScreenWords.w("valley.companion_life.what_you_did"))))
		var dv := int(last["delta"])
		facts.append({"k": _line("card.last_judged", ""), "v": _line("card.judged_up" if dv > 0 else ("card.judged_down" if dv < 0 else "card.judged_even"), "%s").format({"what": dn, "n": absi(dv)})})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:743")
	var trade_terms := friends.terms_words(lv, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:744")
	if trade_terms != "":
		facts.append({"k": ValleyFriends.word("words", "terms"), "v": trade_terms})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:746")
	facts.append_array(heart.card_facts(m, heart.wish(party(lv), slot), ValleyFriends._day(lv)))
	# Their first words about you wait for something you did (a deed they judged): until then there is nothing to say.
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:748")
	var seen := not (m.get("reaction_history", []) as Array).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:749")
	var choices: Array = [
		{"id": "talk", "text": _line("card.talk", ScreenWords.w("valley.companion_life.talk")), "hint": "" if seen else _line("card.talk_not_yet") % String(m["name"]), "enabled": seen},
		{"id": "gear", "text": _line("card.gear", ScreenWords.w("valley.companion_life.give_a_weapon")), "hint": "", "enabled": true},
		{"id": "follow", "text": _line("card.follow", ScreenWords.w("valley.companion_life.follow_me")), "hint": "", "enabled": true},
		{"id": "hold", "text": _line("card.hold", ScreenWords.w("valley.companion_life.hold_here")), "hint": "", "enabled": true},
		{"id": "camp", "text": _line("card.camp", ScreenWords.w("valley.companion_life.make_camp")), "hint": String(camp.get("why", "")), "enabled": bool(camp.get("ok", false))},
		{"id": "dismiss", "text": ScreenWords.put(_line("card.dismiss", ScreenWords.w("valley.companion_life.part_ways_with_s")), [String(m["name"])]), "hint": "", "enabled": true},
		{"id": "leave", "text": _line("card.leave", ScreenWords.w("valley.land.leave")), "hint": "", "enabled": true},
	]
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:758")
	var own_rows := heart.card_choices(lv, slot, m)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:759")
	var stay_row := friends.stay_choice(lv, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:760")
	if not stay_row.is_empty():
		own_rows.append(stay_row)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:762")
	choices = own_rows + choices
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_companion_card:763")
	_present(lv, {"what": "companion", "cid": cid}, {"title": String(m["name"]), "subtitle": sentence(String(m.get("quirk", ""))),
		"body": String(m.get("last_bark", "")) if seen else _line("candidates.%s.accept" % [cid], ""), "facts": facts, "notice": notice, "choices": choices, "show_hints": true,
		"realm_material": "manuscript"})


func _weapons(lv: Node, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _weapons:770")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _weapons:771")
	var m9: Variant = s.get(&"m9_world") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _weapons:772")
	var led: ItemLedger = (m9 as Object).get(&"item_ledger") as ItemLedger if m9 != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _weapons:773")
	if led == null or not led.is_slot_active(slot):
		return out
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _weapons:775")
	var lent := {}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _weapons:776")
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _weapons:777")
	for m: Dictionary in cp.get_party(slot):
		var g: Dictionary = m.get("gear", {})
		if not g.is_empty():
			lent[int(g["item_id"])] = String(m["companion_id"])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _weapons:781")
	for it: ItemModel in led.list_items(slot):
		if it.template_kind == "weapon" and _melee.has(it.base_id) and not lent.has(it.item_id):
			out.append(it)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _weapons:784")
	return out


func _item_name(it: ItemModel) -> String:
	var zzt := Time.get_ticks_usec()
	if it.custom_name != "":
		return it.custom_name
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _item_name:790")
	return it.display_name if it.display_name != "" else it.base_id


func open_gear_card(lv: Node, cid: String, notice: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	var m := _member(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:795")
	if m.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:797")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:798")
	var nm := String(m["name"])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:799")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:800")
	for it: ItemModel in _weapons(lv, slot):
		var row: Dictionary = _melee[it.base_id]
		var kit := gear_kit(String(m.get("weapon_family", "")), it)
		choices.append({"id": "lend:%d" % it.item_id, "text": _line("card.lend") % [nm.split(" ")[0], _item_name(it)],
			"hint": ScreenWords.w("valley.companion_life.strikes_for_their_own", {"family": String(row.get("family", "")), "attack_damage": "%.0f" % [float(kit["attack_damage"])], "attack_damage2": "%.0f" % [float(WarBandData.companion_kit(String(m.get("weapon_family", ""))).get("attack_damage", 13.0))]}), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:805")
	var gear: Dictionary = m.get("gear", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:806")
	if not gear.is_empty():
		choices.append({"id": "take_back", "text": _line("card.take_back") % String(gear.get("name", "")), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:808")
	if choices.is_empty():
		notice = {"title": "", "text": _line("card.no_weapons")} if notice.is_empty() else notice
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:810")
	choices.append({"id": "back", "text": _line("card.back", ScreenWords.w("valley.companion_life.back")), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd open_gear_card:811")
	_present(lv, {"what": "gear", "cid": cid}, {"title": _line("card.gear_title") % nm, "subtitle": "",
		"body": "", "facts": [], "notice": notice, "choices": choices, "show_hints": true, "realm_material": "forge_iron"})


## The kit a companion fights with carrying `it` (a melee weapon of combat/weapons.json): its family's archetype in
## hand, damage scaled by the weapon's swing against the reference blade (20) and its quality, held within
## [0.75, 1.4] of the companion's own kit; armour pierce from the weapon (<= 0.4); poise by the weapon's poise.
func gear_kit(weapon_family: String, it: ItemModel) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var base := WarBandData.companion_kit(weapon_family)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd gear_kit:820")
	var row: Dictionary = _melee.get(it.base_id, {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd gear_kit:821")
	var swing := 0.0
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd gear_kit:822")
	for v: Variant in (row.get("swing", {}) as Dictionary).values():
		swing += float(v)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd gear_kit:824")
	var stats: Dictionary = (it.craft_profile.get("stats", {}) as Dictionary) if it.craft_profile.get("stats") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd gear_kit:825")
	var q := float(QUALITY_MULT.get(String(stats.get("band", "common")), 1.0))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd gear_kit:826")
	var bd := float(base.get("attack_damage", 13.0))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd gear_kit:827")
	var arch := WeaponMeshFactory.map_weapon_id_to_archetype(it.base_id, row)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd gear_kit:828")
	var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd gear_kit:829")
	return {
		"archetype": arch,
		"tier": String(base.get("tier", "steel")),
		"shield": String(base.get("shield", "")) if hands == 1 else "",
		"attack_damage": clampf(bd * (maxf(swing, 1.0) / REF_SWING) * q, bd * DMG_MIN_MULT, bd * DMG_MAX_MULT),
		"armor_pierce": clampf(float(row.get("ap", base.get("armor_pierce", 0.1))), 0.0, 0.4),
		"poise_damage": clampf(float(base.get("poise_damage", 16.0)) * float(row.get("poise", 1.0)),
			float(base.get("poise_damage", 16.0)) * 0.7, float(base.get("poise_damage", 16.0)) * 1.5),
		"family": String(row.get("family", "")),
	}


func _apply_kit(lv: Node, slot: int, cid: String, kit: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var b := _band(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _apply_kit:843")
	var bm := b.member(slot, cid) if b != null else {}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _apply_kit:844")
	if bm.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _apply_kit:846")
	for k: String in ["archetype", "tier", "shield"]:
		bm[k] = String(kit.get(k, bm.get(k, "")))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _apply_kit:848")
	for k: String in ["attack_damage", "armor_pierce", "poise_damage"]:
		bm[k] = float(kit.get(k, bm.get(k, 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _apply_kit:850")
	ValleyWarBand.of(lv).refit_body(slot, cid)


## Hands the ledger weapon `item_id` to `cid` (the item stays the player's; the companion carries it).
func lend_weapon(lv: Node, cid: String, item_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:856")
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:857")
	var m := _member(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:858")
	var it: ItemModel = null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:859")
	for w: ItemModel in _weapons(lv, slot):
		if w.item_id == item_id:
			it = w
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:862")
	if m.is_empty() or it == null:
		last_gear = {"ok": false, "error": "no such weapon to hand over"}
		return last_gear
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:865")
	var kit := gear_kit(String(m.get("weapon_family", "")), it)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:866")
	var prev: Dictionary = m.get("gear", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:867")
	var r := cp.set_companion_gear(slot, cid, {"item_id": it.item_id, "base_id": it.base_id, "name": _item_name(it),
		"family": String(kit["family"]), "archetype": String(kit["archetype"])})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:869")
	if not bool(r.get("ok", false)):
		last_gear = r
		return r
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:872")
	_apply_kit(lv, slot, cid, kit)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:873")
	var led: ItemLedger = _session(lv).get(&"m9_world").get(&"item_ledger") as ItemLedger
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:874")
	if int((led.slot_state(slot).get("equipment", {}) as Dictionary).get("main_hand", 0)) == it.item_id:
		led.submit_command(slot, "unequip_item", {"equip_slot": "main_hand"})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:876")
	var nm := String(m["name"])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:877")
	_say(lv, slot, cid, nm, "gear", _line("gear.given") % [nm.split(" ")[0], _item_name(it)], null)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:878")
	last_gear = {"ok": true, "companion_id": cid, "item_id": it.item_id, "kit": kit, "previous": prev}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lend_weapon:879")
	return last_gear


func take_back_weapon(lv: Node, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:884")
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:885")
	var m := _member(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:886")
	var gear: Dictionary = m.get("gear", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:887")
	if m.is_empty() or gear.is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:889")
	cp.set_companion_gear(slot, cid, {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:890")
	var kit := WarBandData.companion_kit(String(m.get("weapon_family", "")))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:891")
	_apply_kit(lv, slot, cid, kit)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:892")
	var nm := String(m["name"])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:893")
	_say(lv, slot, cid, nm, "gear", _line("gear.returned") % [nm.split(" ")[0], String(gear.get("name", ""))], null)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:894")
	last_gear = {"ok": true, "companion_id": cid, "returned": gear}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd take_back_weapon:895")
	return last_gear


# ------------------------------------------------------------------ camp

## Whether the party may camp here now: {ok, why}.
func camp_check(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:903")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:904")
	if cp == null or cp.get_party(slot).is_empty():
		return {"ok": false, "why": ""}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:906")
	if bool(lv.get(&"_in_dungeon")):
		return {"ok": false, "why": _line("card.camp_not_here")}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:908")
	var minute := FlagonDoor.valley_minute_of_day(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:909")
	if minute < CAMP_FROM_MIN and minute >= CAMP_TO_MIN:
		return {"ok": false, "why": _line("card.camp_not_now")}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:911")
	var tick := _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:912")
	var day := tick / 1440
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:913")
	var fresh := false
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:914")
	for m: Dictionary in cp.get_party(slot):
		if int(m.get("last_camp_day", -1)) != day:
			fresh = true
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:917")
	if not fresh:
		return {"ok": false, "why": _line("card.camp_done_today")}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd camp_check:919")
	return {"ok": true, "why": ""}


func _tick(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _tick:924")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _tick:925")
	return maxi(0, int((ch as Object).call(&"get_tick"))) if ch != null else 0


## Lights a fire where the player stands and rests the party till first light (the valley's own clock).
func make_camp(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := camp_check(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:931")
	if not bool(chk.get("ok", false)):
		last_camp = {"ok": false, "error": String(chk.get("why", ""))}
		return last_camp
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:934")
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:935")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:936")
	var pa := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:937")
	var fwd := Vector3(sin(pa.rotation.y), 0.0, cos(pa.rotation.y)) if pa != null else Vector3.FORWARD
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:938")
	var fp := (pa.global_position if pa != null else Vector3.ZERO) + fwd * 1.6
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:939")
	fp.y = _ground(lv, fp.x, fp.z, fp.y)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:940")
	_light_fire(lv, fp)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:941")
	_say(lv, slot, "", "", "camp", _line("camp.lit"), null)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:942")
	var t0 := _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:943")
	var minute0 := FlagonDoor.valley_minute_of_day(lv)
	# The band rests: wounds mend and morale is restored, as WarBand's own campfire rest.
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:945")
	var b := _band(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:946")
	if b != null:
		for bm: Dictionary in b.living(slot):
			bm["hp"] = float(bm["max_hp"])
			var bd := ValleyWarBand.of(lv).body_of(slot, String(bm["id"]))
			var a := bd.get("actor") as EncounterActor
			if a != null and is_instance_valid(a):
				a.vitals.hp = float(bm["max_hp"])
		b.morale_restore(slot, String(WarBandData.morale().get("rest", "campfire_rest")))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:954")
	var by_fire := 0
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:955")
	for m: Dictionary in cp.get_party(slot):
		if by_fire >= 2:
			break
		var c_id := String(m["companion_id"])
		var c_line := companion_line(lv, c_id, "camp", true)
		if c_line != "":
			_say(lv, slot, c_id, String(m["name"]), "camp_talk", _line("reaction_toast", "%s: \"%s\"") % [String(m["name"]), c_line], null, c_line)
			by_fire += 1
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:963")
	var banter := cp.trigger_camp_banter(slot, t0) if cp.get_party(slot).size() >= 2 else {}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:964")
	if banter.is_empty():
		var only: Array = cp.get_party(slot)
		_say(lv, slot, String(only[0]["companion_id"]), String(only[0]["name"]), "camp", _line("camp.solo") % String(only[0]["name"]), null)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:967")
	var rest := cp.camp_rest(slot, t0, CAMP_NUDGE, CAMP_CEILING)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:968")
	var warmed: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:969")
	for r: Dictionary in rest.get("rested", []):
		if int(r["delta"]) > 0:
			warmed.append(String(r["name"]).split(" ")[0])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:972")
	if not warmed.is_empty():
		_say(lv, slot, "", "", "camp", _line("camp.nudge") % ", ".join(warmed), null)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:974")
	last_camp = {"ok": true, "tick_before": t0, "minute_before": minute0, "banter": banter.get("banter", {}), "rest": rest, "fire": fp}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:975")
	heart.did(lv, slot, "Camp", "")  # l10n: ok (a deed's kind in the rules)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:976")
	last_camp["slept"] = ValleyOrientation.sleep_until_morning(lv, _camp_morning.bind(lv, last_camp))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd make_camp:977")
	return last_camp


func _camp_morning(lv: Node, camp: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_say(lv, _slot(lv), "", "", "camp", _line("camp.morning"), null)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _camp_morning:982")
	camp["tick_after"] = _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _camp_morning:983")
	camp["minute_after"] = FlagonDoor.valley_minute_of_day(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _camp_morning:984")
	if lv.has_method(&"request_valley_autosave"):
		lv.call(&"request_valley_autosave", AutosaveManager.TRIGGER_SLEEP, ScreenWords.w("valley.companion_life.camp_with_the_party"), false)


func _light_fire(lv: Node, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var root := _root_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:990")
	if _fire != null and is_instance_valid(_fire):
		_fire.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:992")
	_fire = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:993")
	_fire.name = "CampFire"
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:994")
	root.add_child(_fire)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:995")
	_fire.global_position = at
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:996")
	var f := VoxelFlame.new()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:997")
	f.size = 1.1
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:998")
	f.position = Vector3(0.0, 0.05, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:999")
	_fire.add_child(f)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:1000")
	var l := OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:1001")
	l.light_color = Color(1.0, 0.62, 0.3)  # firelight, the same amber as the valley's other fires
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:1002")
	l.light_energy = 2.2
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:1003")
	l.omni_range = 7.0
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:1004")
	l.position = Vector3(0.0, 0.8, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:1005")
	_fire.add_child(l)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _light_fire:1006")
	_fire_t = FIRE_S


func _tick_fire(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _fire == null or not is_instance_valid(_fire):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _tick_fire:1012")
	_fire_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _tick_fire:1013")
	if _fire_t <= 0.0:
		_fire.queue_free()
		_fire = null


func fire_node() -> Node3D:
	var zzt := Time.get_ticks_usec()
	return _fire if _fire != null and is_instance_valid(_fire) else null


# ------------------------------------------------------------------ cards

func _present(lv: Node, ctx: Dictionary, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var root := _root_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _present:1026")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CompanionCard"
		root.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _present:1032")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _present:1033")
	_card_ctx = ctx
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _present:1034")
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _present:1035")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()


func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := _lv
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_choice:1051")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_choice:1053")
	var cid := String(_card_ctx.get("cid", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_choice:1054")
	var what := String(_card_ctx.get("what", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_choice:1055")
	if id == "leave" or id == "":
		close_card()
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_choice:1058")
	match what:
		"talk":
			if id.begins_with("answer:"):
				var r := answer_talk(lv, cid, id.substr(7))
				open_recruit_card(lv, cid, {"title": "", "text": String(r.get("line", ""))})
		"recruit":
			if id == "hear":
				open_talk_card(lv, cid)
			elif id == "join":
				var r := try_recruit(lv, cid)
				if bool(r.get("ok", false)):
					close_card()
				else:
					open_recruit_card(lv, cid, {"title": String(r.get("name", "")), "text": String(r.get("line", ""))})
		"companion":
			_companion_choice(lv, cid, id)
		"met":
			var said := heart.met_choice(lv, cid, id)
			open_recruit_card(lv, cid, {"title": "", "text": said})
		"gear":
			if id == "back":
				open_companion_card(lv, cid)
			elif id == "take_back":
				take_back_weapon(lv, cid)
				open_companion_card(lv, cid)
			elif id.begins_with("lend:"):
				var r := lend_weapon(lv, cid, int(id.substr(5)))
				if bool(r.get("ok", false)):
					open_companion_card(lv, cid)
				else:
					open_gear_card(lv, cid, {"title": "", "text": String(r.get("error", ""))})


func _companion_choice(lv: Node, cid: String, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _companion_choice:1093")
	var m := _member(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _companion_choice:1094")
	if m.is_empty():
		close_card()
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _companion_choice:1097")
	var nm := String(m["name"])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _companion_choice:1098")
	if id.begins_with("wish_") or id.begins_with("grudge_"):
		var said := heart.choose(lv, slot, cid, id)
		open_companion_card(lv, cid, {"title": nm, "text": said} if said != "" else {})
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _companion_choice:1102")
	match id:
		"stay":
			friends.stay_on(lv, slot, cid)
			open_companion_card(lv, cid)
		"talk":
			if not has_judged(lv, cid):         # nothing seen of how you go about things yet (audit 1 item 7): the card says so
				open_companion_card(lv, cid)
				return
			var said := companion_line(lv, cid, situation(lv, cid), true)
			var line := _line("reaction_toast", "%s: \"%s\"") % [nm, said]
			if said == "":                     # said everything they had today: no line twice in a day
				var sp := memory(lv).pick(slot, "companion.spent", doc.get("talk_spent", []), {"speaker": cid.hash()})
				line = ScreenWords.put(String(sp.get("text", ScreenWords.w("valley.companion_life.s_says_nothing"))), [nm])
				_say(lv, slot, cid, nm, "talk_spent", line, null)
			else:
				_say(lv, slot, cid, nm, "talk", line, null, said)
			open_companion_card(lv, cid, {"title": nm, "text": line})
		"gear":
			open_gear_card(lv, cid)
		"follow", "hold":
			ValleyWarBand.of(lv).shout(slot, id)
			_session(lv).call(&"submit_sim_command", slot, &"companion_order", {"order": id})
			close_card()
		"camp":
			close_card()
			make_camp(lv)
		"dismiss":
			close_card()
			_session(lv).call(&"submit_sim_command", slot, &"dismiss_companion", {"companion_id": cid})
			var cp := party(lv)
			_reconcile_departures(lv, cp, slot)


# ------------------------------------------------------------------ opinions, leaving and death

## What `cid` says when you talk to them: nothing until they have judged a deed of yours; then their own words for where
## they stand, picked by LineMemory from their pools for the moment (never the same line twice in a day; "" when spent).
func talk_line(lv: Node, cid: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not has_judged(lv, cid):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd talk_line:1142")
	var said := companion_line(lv, cid, situation(lv, cid), true)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd talk_line:1143")
	return _line("talk.said", "%s: \"%s\"") % [String(_member(lv, cid)["name"]), said] if said != "" else ""


## Whether `cid`, travelling with you, has judged a deed of yours yet (before that, talk is not open: audit 1 item 7).
func has_judged(lv: Node, cid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var m := _member(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd has_judged:1149")
	return not m.is_empty() and not (m.get("reaction_history", []) as Array).is_empty()


## A valley deed of `rec`'s slot that a waiting companion's "deed" terms ask for ("Kind" or "Kind:subkind prefix")
## earns them, once; the player is told by name.
func _earn_by_deed(lv: Node, cp: CompanionParty, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := int(rec.get("slot", -1))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _earn_by_deed:1156")
	if not cp.has_slot(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _earn_by_deed:1158")
	var kind := String(rec.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _earn_by_deed:1159")
	var sub := String(rec.get("subkind", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _earn_by_deed:1160")
	for cid: String in _waiting(cp, slot):
		var want: Variant = _terms(cid).get("deed", [])
		if not (want is Array) or cp.terms_earned(slot, cid) != "":
			continue
		if ValleyCompanionHeart.deed_fits(want, kind, sub) and cp.earn_terms(slot, cid, "deed:%s:%s" % [kind, sub]):
			var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid))
			_say(lv, slot, cid, nm, "earned", _line("candidates.%s.earned" % [cid]), null)


func _bind_deeds(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bind_deeds:1171")
	var dl: Variant = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bind_deeds:1172")
	if dl == null or dl == _deeds_bound:
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bind_deeds:1174")
	if _deeds_bound != null and is_instance_valid(_deeds_bound) and _deeds_bound.is_connected(&"deed_recorded", _on_deed):
		_deeds_bound.disconnect(&"deed_recorded", _on_deed)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bind_deeds:1176")
	_deeds_bound = dl
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bind_deeds:1177")
	if (dl as Object).has_signal(&"deed_recorded"):
		(dl as Object).connect(&"deed_recorded", _on_deed)


## A valley deed of a slot (ValleyDeeds.record): its companions judge it (CompanionParty.apply_deed), unless it is
## a Chronicle signature deed ValleySession.perform_deed already put before them. Their words come from the log.
func _on_deed(rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := _lv
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1185")
	if lv == null or not is_instance_valid(lv) or not bool(rec.get("ok", true)):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1187")
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1188")
	var slot := int(rec.get("slot", -1))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1189")
	if cp == null or not cp.has_slot(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1191")
	_earn_by_deed(lv, cp, rec)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1192")
	if cp.get_party(slot).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1194")
	heart.saw(lv, slot, rec)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1195")
	heart.did(lv, slot, String(rec.get("kind", "")), String(rec.get("subkind", "")))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1196")
	var ck := String(rec.get("chronicle", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1197")
	if ck in CHRONICLE_JUDGED and bool(rec.get("chronicle_ok", false)):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1199")
	var kind := String(DEED_MAP.get(String(rec.get("kind", "")), ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1200")
	if kind == "" or cp.resolve_canonical_deed(kind) == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1202")
	var tk := _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1203")
	var r := cp.apply_deed(slot, kind, 1.0, {"note": String(rec.get("subkind", "")), "tick": tk})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1204")
	var again: Array = r.get("repeats", [])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1205")
	var key := "%d:%s" % [slot, kind]
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_deed:1206")
	if not again.is_empty() and int(_repeat_told.get(key, -1)) != tk / 1440:
		_repeat_told[key] = tk / 1440                # said once a day for a kind of deed
		_say(lv, slot, "", "", "repeat", _line("repeat_toast") % (String(again[0]) if again.size() == 1 else _line("repeat_all", ScreenWords.w("valley.companion_life.your_companions"))), null)


var _repeat_told: Dictionary = {}       # "slot:kind" -> the day it was said that such a deed counts once a day


# ------------------------------------------------------------------ the bond (docs/cloud/x/LIFE_GAPS.md, plan 1)

## Whether `cid` walks in `slot`'s band, is on their feet and stands within `reach_m` of the slot's player.
static func beside(wb: ValleyWarBand, slot: int, cid: String, reach_m := BOND_REACH_M) -> bool:
	var zzt := Time.get_ticks_usec()
	if wb == null or bool(wb.host.get(&"_in_dungeon")):          # nobody follows underground
		return false
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd beside:1220")
	var b := wb.band()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd beside:1221")
	var m := b.member(slot, cid) if b != null else {}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd beside:1222")
	var lead := wb.leader(slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd beside:1223")
	var bd := wb.body_of(slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd beside:1224")
	var a := bd.get("actor") as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd beside:1225")
	if m.is_empty() or not bool(m.get("alive", true)) or bool(m.get("down", false)) or lead == null or a == null or not is_instance_valid(a):
		return false
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd beside:1227")
	return not a.is_down() and not a.dead and float(bd.get("corpse_t", -1.0)) <= 0.0 and a.global_position.distance_to(lead.global_position) <= reach_m


## `mods` (RigActor.skill_mods, {} for an untrained hand) with what the loyal companions beside `slot`'s player give:
## poise_mult and draw_mult within WeaponSkills.FELT_CAPS; block_stamina_mult, poise_taken_mult, stamina_regen_mult and
## backstab_mult read by RigActor and DungeonFight; loot_coin_mult by loot_coin. Each perk is one person's and an oath
## notable's only adds poise, so the party's cap bounds the rest. The same `mods` when nobody's bond is felt.
static func bond_mods(cp: CompanionParty, wb: ValleyWarBand, slot: int, mods: Dictionary, reach_m := BOND_REACH_M) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cp == null or wb == null:
		return mods
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd bond_mods:1237")
	var out := mods
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd bond_mods:1238")
	var caps := WeaponSkills.FELT_CAPS
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd bond_mods:1239")
	var fam := String(mods.get("family", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd bond_mods:1240")
	for p: Dictionary in cp.get_active_loyalty_perks(slot):
		if not beside(wb, slot, String(p["companion_id"]), reach_m):
			continue
		if is_same(out, mods):
			out = mods.duplicate()
		if p.has("poise_break_add") and String(p.get("with_family", fam)) == fam:
			var now := float(out.get("poise_mult", 1.0))
			out["poise_mult"] = snappedf(maxf(now, minf(now * (1.0 + float(p["poise_break_add"])), float(caps["poise_mult_max"]))), 0.0001)
		if p.has("draw_speed_mult") and fam == "ranged":
			var dr := float(out.get("draw_mult", 1.0))
			out["draw_mult"] = snappedf(maxf(dr, minf(dr * float(p["draw_speed_mult"]), float(caps["draw_mult_max"]))), 0.0001)
		if p.has("stagger_resist_add"):
			out["poise_taken_mult"] = minf(float(out.get("poise_taken_mult", 1.0)), 1.0 - float(p["stagger_resist_add"]))
		if p.has("backstab_bonus"):
			out["backstab_mult"] = 1.0 + float(p["backstab_bonus"])
		for k: String in ["block_stamina_mult", "stamina_regen_mult", "loot_coin_mult"]:
			if p.has(k):                               # two who give the same: the better of them, never both
				var was := float(out.get(k, 1.0))
				out[k] = minf(was, float(p[k])) if k == "block_stamina_mult" else maxf(was, float(p[k]))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd bond_mods:1259")
	return out


## Coin found on a body or in a hoard, with a loyal cutpurse beside `slot`'s player.
static func loot_coin(lv: Node, slot: int, found: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd loot_coin:1265")
	var pr: Variant = (s as Object).get(&"progression") if s != null and is_instance_valid(s) else null
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd loot_coin:1266")
	if pr == null or found <= 0:
		return found
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd loot_coin:1268")
	var wb := lv.get_node_or_null(ValleyWarBand.NODE_NAME) as ValleyWarBand
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd loot_coin:1269")
	return roundi(float(found) * float(bond_mods((pr as Object).get(&"companion_party"), wb, slot, {}).get("loot_coin_mult", 1.0)))


func _body_actor(lv: Node, slot: int, cid: String) -> EncounterActor:
	var zzt := Time.get_ticks_usec()
	var bd := ValleyWarBand.of(lv).body_of(slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _body_actor:1274")
	var a := bd.get("actor") as EncounterActor
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _body_actor:1275")
	return a if a != null and is_instance_valid(a) else null


func _voice(lv: Node, slot: int, e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var kind := String(e.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _voice:1280")
	var cid := String(e.get("companion_id", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _voice:1281")
	var nm := String(e.get("speaker", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _voice:1282")
	var line := String(e.get("line", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _voice:1283")
	match kind:
		"reaction", "warning_bark", "loyalty_unlocked", "walked_out":
			var nature := deed_nature(lv, String(e.get("deed_kind", "")))
			if nature != "":
				_recent[slot] = {"kind": nature, "tick": _tick(lv), "cid": ""}
				if kind == "reaction" and int(e.get("delta", 0)) != 0:
					var own := companion_line(lv, cid, nature)      # their own words for it, not heard today
					line = own if own != "" else line
			if kind != "reaction":                    # the bond's great turns: from their pool too, and nobody else's words today
				var turn := String({"warning_bark": "strained", "loyalty_unlocked": "loyal", "walked_out": "broken"}[kind])
				var pool: Variant = ((party(lv).catalog.get(cid, {}) as Dictionary).get("barks", {}) as Dictionary).get(turn, [])
				if pool is Array and not (pool as Array).is_empty():
					line = String(memory(lv).pick(slot, "companion.bark.%s.%s" % [voice_of(lv, cid), turn], pool, {"speaker": cid.hash()}).get("text", line))
			_say(lv, slot, cid, nm, kind, _line("reaction_toast", "%s: \"%s\"") % [nm, line], _body_actor(lv, slot, cid), line)
			heart.judged(lv, slot, e)
			if kind == "warning_bark":
				_say(lv, slot, cid, nm, "strained", _line("strained_toast") % nm, null)
			elif kind == "loyalty_unlocked":
				var lp: Dictionary = _member(lv, cid).get("loyalty_perk", {})
				_say(lv, slot, cid, nm, "loyal", _line("loyal_toast") % [nm, String(lp.get("name", "")), String(lp.get("desc", ""))], null)
		"companion_fallen":
			_say(lv, slot, cid, nm, "fallen", ScreenWords.put(_line("fallen_toast", ScreenWords.w("valley.companion_life.s_is_dead")), [nm]), null)
			var grief: Array = doc.get("grief", [])
			var n := 0
			for m: Dictionary in party(lv).get_party(slot):
				if n >= 2 or grief.is_empty():
					break
				var g := String(grief[(n + spoken.size()) % grief.size()]) % String(m["name"])
				_say(lv, slot, String(m["companion_id"]), String(m["name"]), "grief", g, _body_actor(lv, slot, String(m["companion_id"])))
				n += 1
		"companion_wounded":
			_say(lv, slot, cid, nm, "wounded", line, null)
		"camp_banter":
			_say(lv, slot, "", String(e.get("speaker_a", "")), "camp_banter", line, null)


## Companions the band still carries but the party no longer has: walked out or sent away (the body walks off,
## the weapon is left behind), or dead (the band's corpse stays where it fell; WarBand already let the member go).
func _reconcile_departures(lv: Node, cp: CompanionParty, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var b := _band(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _reconcile_departures:1323")
	if b == null or cp == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _reconcile_departures:1325")
	var dep := cp.get_departed(slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _reconcile_departures:1326")
	var wb := ValleyWarBand.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _reconcile_departures:1327")
	for bm: Dictionary in b.members(slot).duplicate():
		if String(bm.get("source", "")) != "companion":
			continue
		var cid := String(bm.get("companion_id", ""))
		if not cp.get_companion(slot, cid).is_empty():
			continue
		var d: Dictionary = dep.get(cid, {})
		var st := String(d.get("status", "dismissed"))
		var nm := String(d.get("name", bm.get("name", cid)))
		var actor := wb.detach_body(slot, cid)
		wb.dismiss(slot, String(bm["id"]))
		if actor != null:
			_leaving.append({"actor": actor, "t": LEAVE_WALK_S})
		if String(d.get("reason", "")).begins_with("betrayed_"):
			pass                                         # told as it was found out (ValleyCompanionHeart._turn)
		elif st == "walked_out":
			_say(lv, slot, cid, nm, "walked_out", _line("walked_out_toast") % nm, null)
		elif st == "dismissed":
			_say(lv, slot, cid, nm, "dismissed", _line("dismissed_line") % nm, actor)
		var gname := String((_known.get(cid, {}) as Dictionary).get("gear", ""))
		if gname != "":
			_say(lv, slot, cid, nm, "gear", _line("gear.left_behind") % [nm.split(" ")[0], gname], null)
		_known.erase(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _reconcile_departures:1350")
	for cid: String in _known.keys():
		if cp.get_companion(slot, cid).is_empty():
			_known.erase(cid)


func _refresh_known(lv: Node, cp: CompanionParty, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	for m: Dictionary in cp.get_party(slot):
		_known[String(m["companion_id"])] = {"name": String(m["name"]), "gear": String((m.get("gear", {}) as Dictionary).get("name", ""))}


func _tick_leaving(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _leaving.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _tick_leaving:1363")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _tick_leaving:1364")
	var pp: Vector3 = (pa as Node3D).global_position if pa != null and is_instance_valid(pa) else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _tick_leaving:1365")
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _tick_leaving:1366")
	for l: Dictionary in _leaving:
		var a := l.get("actor") as EncounterActor
		if a == null or not is_instance_valid(a):
			continue
		l["t"] = float(l["t"]) - dt
		if float(l["t"]) <= 0.0:
			a.queue_free()
			continue
		var p := a.global_position
		var away := Vector3(p.x - pp.x, 0.0, p.z - pp.z)
		away = away.normalized() if away.length() > 0.05 else Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y))
		p += away * LEAVE_SPEED * dt
		p.y = _ground(lv, p.x, p.z, p.y)
		a.place(p, atan2(away.x, away.z))
		a.targets = []
		a.move_speed_now = LEAVE_SPEED
		a.encounter_tick(dt)
		keep.append(l)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _tick_leaving:1384")
	_leaving = keep


func leaving_count() -> int:
	var zzt := Time.get_ticks_usec()
	return _leaving.size()


# ------------------------------------------------------------------ what they say

## The session's LineMemory (or this provider's own, without a session).
func memory(lv: Node) -> LineMemory:
	var zzt := Time.get_ticks_usec()
	var m := LineMemory.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd memory:1396")
	if m != null:
		return m
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd memory:1398")
	if _own_memory == null:
		_own_memory = LineMemory.new()
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd memory:1400")
	return _own_memory


## The lines of `cid` for `sit` (companion_life.json lines; a Chronicle notable speaks the "_any" lines).
func lines_for(cid: String, sit: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var all: Dictionary = doc.get("lines", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lines_for:1406")
	var own: Dictionary = all.get(cid, all.get("_any", {}))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lines_for:1407")
	var voice := voice_of(_lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lines_for:1408")
	if voice.begins_with(ValleyFriends.PREFIX):
		own = ValleyFriends.sec("voices").get(voice, own)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lines_for:1410")
	var a: Array = own.get(sit, [])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lines_for:1411")
	if a.is_empty():
		a = (all.get("_any", {}) as Dictionary).get(sit, [])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd lines_for:1413")
	return a


## A quirk as a line under a name ("capitalize" made a title of it: "Keeps A Battered Vow Book").
static func sentence(t: String) -> String:
	var zzt := Time.get_ticks_usec()
	return t.left(1).to_upper() + t.substr(1)


## Whose pool of words `cid` speaks from: their own, their trade's (a resident asked along), or anybody's. What was heard
## is remembered by the pool, so two who share one never say the same line in a day.
func voice_of(lv: Node, cid: String) -> String:
	var zzt := Time.get_ticks_usec()
	if (doc.get("lines", {}) as Dictionary).has(cid):
		return cid
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd voice_of:1426")
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd voice_of:1427")
	return String((cp.catalog.get(cid, {}) as Dictionary).get("voice", "_any")) if cp != null else "_any"


## A deed's canonical kind ("deed.Theft"), for its name on the card.
func cp_canon(lv: Node, deed_kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd cp_canon:1433")
	return cp.resolve_canonical_deed(deed_kind).replace("deed.", "") if cp != null else ""


## good or cruel for a deed kind (CompanionParty's judgement through a kind and honest soul); "" when neither.
func deed_nature(lv: Node, deed_kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd deed_nature:1439")
	if cp == null or deed_kind == "" or cp.resolve_canonical_deed(deed_kind) == "":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd deed_nature:1441")
	var d := int(cp._compute_approval_delta(deed_kind, NATURE_JUDGE, 1.0).get("delta", 0))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd deed_nature:1442")
	return "good" if d > 0 else ("cruel" if d < 0 else "")


## What `cid` would talk about now: what just happened (taken on, a deed, a fight) for SITUATION_MIN game minutes,
## else the camp fire at night, the rain, the night, or the road.
func situation(lv: Node, cid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1449")
	var now := _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1450")
	var r: Dictionary = _recent.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1451")
	var jt := int((_joined.get(slot, {}) as Dictionary).get(cid, -(1 << 40)))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1452")
	var rt := int(r.get("tick", -(1 << 40))) if String(r.get("cid", "")) in ["", cid] else -(1 << 40)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1453")
	if now - maxi(jt, rt) <= SITUATION_MIN:
		return "joined" if jt > rt else String(r["kind"])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1455")
	var tags := LineMemory.moment_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1456")
	if _fire != null and is_instance_valid(_fire) and ("night" in tags or "dusk" in tags):
		return "camp"
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1458")
	if "rain" in tags or "snow" in tags:
		return "rain"
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1460")
	if "night" in tags:
		return "night"
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd situation:1462")
	return "road"


## One line `cid` says about `sit`, not heard today by the local player: chosen by the moment (weather, hour) and
## the companion's mood. "" when there are no lines.
func companion_line(lv: Node, cid: String, sit: String, quiet_when_spent := false) -> String:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1469")
	var tags := LineMemory.moment_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1470")
	var m := _member(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1471")
	if not m.is_empty():
		tags.append(String(m.get("tier", "neutral")))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1473")
	tags.append(sit)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1474")
	var pool := lines_for(cid, sit)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1475")
	var ctx := {"tags": tags, "speaker": cid.hash(), "quiet_when_spent": quiet_when_spent}
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1476")
	var voice := voice_of(lv, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1477")
	var r := memory(lv).pick(slot, "companion.%s.%s" % [voice, sit], pool, ctx)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1478")
	if r.is_empty() and quiet_when_spent and sit != "road":
		r = memory(lv).pick(slot, "companion.%s.road" % [voice], lines_for(cid, "road"), ctx)   # the moment is spent: the road
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd companion_line:1480")
	return String(r.get("text", ""))


func _bind_combat(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var ce: Variant = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bind_combat:1485")
	if ce == null or not is_instance_valid(ce) or ce == _combat_bound:
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bind_combat:1487")
	_combat_bound = ce
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _bind_combat:1488")
	if (ce as Object).has_signal(&"combat_hit") and not (ce as Object).is_connected(&"combat_hit", _on_combat_hit):
		(ce as Object).connect(&"combat_hit", _on_combat_hit)


## A blow in a fight: for a while after, the party talks of the fight.
func _on_combat_hit(_info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := _lv
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_combat_hit:1495")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_combat_hit:1497")
	var cp := party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_combat_hit:1498")
	if cp == null or cp.get_party(_slot(lv)).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _on_combat_hit:1500")
	_recent[_slot(lv)] = {"kind": "fight", "tick": _tick(lv), "cid": ""}


## When the rain sets in or night falls, one of the party says so (in turn, from their own lines).
func _remark_on_moment(lv: Node, cp: CompanionParty, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var party_now := cp.get_party(slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1506")
	if party_now.is_empty():
		_moment.erase(slot)
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1509")
	var tags := LineMemory.moment_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1510")
	var key := ("rain" if ("rain" in tags or "snow" in tags) else "dry") + ("/night" if "night" in tags else "/day")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1511")
	var was := String(_moment.get(slot, ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1512")
	_moment[slot] = key
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1513")
	if was == "" or was == key:
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1515")
	var sit := ""
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1516")
	if key.begins_with("rain") and not was.begins_with("rain"):
		sit = "rain"
	elif key.ends_with("/night") and not was.ends_with("/night"):
		sit = "night"
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1520")
	if sit == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1522")
	var m: Dictionary = party_now[posmod(spoken.size(), party_now.size())]
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1523")
	var c_id := String(m["companion_id"])
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1524")
	var said := companion_line(lv, c_id, sit, true)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _remark_on_moment:1525")
	if said != "":
		_say(lv, slot, c_id, String(m["name"]), sit, _line("reaction_toast", "%s: \"%s\"") % [String(m["name"]), said], null, said)


# ------------------------------------------------------------------ words

## One line said: a bark over `actor` (or the speaker's band body) when there is one, and a toast; kept in `spoken`.
func _say(lv: Node, slot: int, cid: String, nm: String, kind: String, toast: String, actor: EncounterActor, bark := "") -> void:
	var zzt := Time.get_ticks_usec()
	if toast == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _say:1535")
	spoken.append({"slot": slot, "cid": cid, "name": nm, "kind": kind, "line": toast})
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _say:1536")
	if spoken.size() > 256:
		spoken = spoken.slice(128)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _say:1538")
	if slot != _slot(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _say:1540")
	var a := actor
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _say:1541")
	if a == null and cid != "":
		a = _body_actor(lv, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _say:1543")
	if a != null and is_instance_valid(a) and a.is_inside_tree():
		BarkLabel.spawn(a.get_parent(), a.global_position + Vector3(0.0, a.figure_height, 0.0), bark if bark != "" else toast, 3.0, 30, a.actor_id)
		if bark != "":
			WorldSound.utter(a, {"key": cid if cid != "" else nm, "sex": String(look_of(cid).get("sex", "")), "node": weakref(a)}, bark, a.global_position + Vector3.UP * 1.55)   # cloud AU
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _say:1547")
	var h: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_companion_life.gd _say:1548")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", toast)
