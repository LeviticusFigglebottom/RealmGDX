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
	friends._life = weakref(self)
	heart._life = weakref(self)
	var raw: Variant = DataRoot.load_json(DATA)
	doc = raw if raw is Dictionary else {}
	var w: Variant = DataRoot.load_json("combat/weapons.json")
	if w is Dictionary and (w as Dictionary).get("melee") is Array:
		for r_v: Variant in (w as Dictionary)["melee"]:
			if r_v is Dictionary:
				_melee[String((r_v as Dictionary).get("id", ""))] = r_v


# ------------------------------------------------------------------ wiring

func _session(lv: Node) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q70(lv)
	ValleyLife.QE("valley_companion_life._session", _qt)
	return _qr


func _session_q70(lv: Node) -> Object:
	var s: Variant = lv.get(&"session") if lv != null else null
	return s as Object if s != null and is_instance_valid(s) else null


func party(lv: Node) -> CompanionParty:
	var _qt := ValleyLife.QB()
	var _qr: CompanionParty = party_q70(lv)
	ValleyLife.QE("valley_companion_life.party", _qt)
	return _qr


func party_q70(lv: Node) -> CompanionParty:
	var s := _session(lv)
	var pr: Variant = s.get(&"progression") if s != null else null
	return (pr as Object).get(&"companion_party") as CompanionParty if pr != null else null


func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q70(lv)
	ValleyLife.QE("valley_companion_life._slot", _qt)
	return _qr


func _slot_q70(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


func _band(lv: Node) -> WarBand:
	var _qt := ValleyLife.QB()
	var _qr: WarBand = _band_q70(lv)
	ValleyLife.QE("valley_companion_life._band", _qt)
	return _qr


func _band_q70(lv: Node) -> WarBand:
	return ValleyWarBand.of(lv).band() if lv != null else null


func _root_of(lv: Node) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _root_of_q70(lv)
	ValleyLife.QE("valley_companion_life._root_of", _qt)
	return _qr


func _root_of_q70(lv: Node) -> Node3D:
	if _root != null and is_instance_valid(_root) and _root.get_parent() == lv:
		return _root
	_root = lv.get_node_or_null(NODE_NAME) as Node3D
	if _root == null:
		_root = Node3D.new()
		_root.name = NODE_NAME
		lv.add_child(_root)
	_cand.clear()
	return _root


func _line(path: String, fallback := "") -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _line_q70(path, fallback)
	ValleyLife.QE("valley_companion_life._line", _qt)
	return _qr


func _line_q70(path: String, fallback := "") -> String:
	var cur: Variant = doc
	for k: String in path.split("."):
		if not (cur is Dictionary) or not (cur as Dictionary).has(k):
			return fallback
		cur = (cur as Dictionary)[k]
	return String(cur) if cur is String else fallback


## How a companion is dressed (companion_life.json "look": NpcAssembler.look_for's fields); {} for anyone else. The
## war band dresses them the same once they walk with the player.
static func look_of(cid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = look_of_q70(cid)
	ValleyLife.QE("valley_companion_life.look_of", _qt)
	return _qr


static func look_of_q70(cid: String) -> Dictionary:
	if _looks.is_empty():
		var d: Variant = DataRoot.load_json(DATA)
		for k: Variant in ((d as Dictionary).get("candidates", {}) as Dictionary) if d is Dictionary else {}:
			# One face from the first meeting on: the seed is the companion's own id, waiting or walking with you.
			var sd := absi(String(k).hash()) % 1000003
			_looks[String(k)] = (((d as Dictionary)["candidates"] as Dictionary)[k] as Dictionary).get("look", {}).merged({"person_seed": sd, "lineage_seed": sd / 3 + 1})
	return _looks.get(cid, {})


static var _looks: Dictionary = {}


func _cand_def(cid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _cand_def_q70(cid)
	ValleyLife.QE("valley_companion_life._cand_def", _qt)
	return _qr


func _cand_def_q70(cid: String) -> Dictionary:
	return ((doc.get("candidates", {}) as Dictionary).get(cid, {}) as Dictionary)


func _ground(lv: Node, x: float, z: float, fallback := 0.0) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ground_q70(lv, x, z, fallback)
	ValleyLife.QE("valley_companion_life._ground", _qt)
	return _qr


func _ground_q70(lv: Node, x: float, z: float, fallback := 0.0) -> float:
	var w: Variant = lv.get(&"world") if lv != null else null
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	return fallback


## Where `cid` waits to be asked (on the ground), or Vector3.INF when the valley has no such place.
func place_of(lv: Node, cid: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = place_of_q70(lv, cid)
	ValleyLife.QE("valley_companion_life.place_of", _qt)
	return _qr


func place_of_q70(lv: Node, cid: String) -> Vector3:
	var d := _cand_def(cid)
	if d.is_empty():
		return Vector3.INF
	var base := Vector3.INF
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
	if not base.is_finite():
		return Vector3.INF
	var off: Array = d.get("offset", [0.0, 0.0])
	var p := Vector3(base.x + float(off[0]), 0.0, base.z + float(off[1]))
	p.y = _ground(lv, p.x, p.z, base.y)
	return p


func _waiting(cp: CompanionParty, slot: int) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = _waiting_q70(cp, slot)
	ValleyLife.QE("valley_companion_life._waiting", _qt)
	return _qr


func _waiting_q70(cp: CompanionParty, slot: int) -> Array[String]:
	var out: Array[String] = []
	if cp == null or not cp.has_slot(slot) or AwayTown.is_away(_lv):   # cloud Y: they wait in the home town
		return out
	var dep := cp.get_departed(slot)
	var ids: Array = (doc.get("candidates", {}) as Dictionary).keys()
	ids.sort()
	for id_v: Variant in ids:
		var cid := String(id_v)
		if not cp.catalog.has(cid) or not cp.get_companion(slot, cid).is_empty():
			continue
		if dep.has(cid) and String((dep[cid] as Dictionary).get("status", "")) in ["walked_out", "dead"] and heart.met(cp, slot, cid).is_empty():
			continue
		out.append(cid)
	return out


# ------------------------------------------------------------------ the ValleyLife contract

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q70(lv, pos, _fwd)
	ValleyLife.QE("valley_companion_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q70(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	_lv = lv
	var out: Array = []
	var cp := party(lv)
	var slot := _slot(lv)
	if cp == null or bool(lv.get(&"_in_dungeon")):
		return out
	for cid: String in _cand:
		var a := _cand[cid] as EncounterActor
		if a == null or not is_instance_valid(a):
			continue
		var ap := a.global_position
		if Vector2(ap.x - pos.x, ap.z - pos.z).length() <= OFFER_RADIUS_M:
			out.append({"id": "comp:ask:" + cid, "pos": Vector3(ap.x, pos.y, ap.z), "reach": ASK_REACH_M, "fixed": false,
				"what": "ask", "cid": cid})
	if ValleyBandView.foes_engaged(lv, slot):         # lane N review (item 9): no follower offers E while enemies fight you
		return out
	var wb := ValleyWarBand.of(lv)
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
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q70(lv, t)
	ValleyLife.QE("valley_companion_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q70(lv: Node, t: Dictionary) -> String:
	var cp := party(lv)
	var cid := String(t.get("cid", ""))
	var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid)) if cp != null else cid
	if String(t.get("what", "")) == "ask":
		if not heart.met(cp, _slot(lv), cid).is_empty():
			return "[@interact] " + ScreenWords.put(_line("prompts.card", ScreenWords.w("valley.companion_life.speak_with_s")), [nm])
		return "[@interact] " + ScreenWords.put(_line("prompts.ask", ScreenWords.w("valley.companion_life.ask_s_to_join_you")), [nm])
	return "[@interact] " + ScreenWords.put(_line("prompts.card", ScreenWords.w("valley.companion_life.speak_with_s")), [nm])


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q70(lv, t)
	ValleyLife.QE("valley_companion_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q70(lv: Node, t: Dictionary) -> bool:
	_lv = lv
	var cid := String(t.get("cid", ""))
	if cid == "" or party(lv) == null:
		return false
	if String(t.get("what", "")) == "ask":
		open_recruit_card(lv, cid)
	else:
		open_companion_card(lv, cid)
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q70(lv, dt)
	ValleyLife.QE("valley_companion_life.on_valley_tick", _qt)


func on_valley_tick_q70(lv: Node, dt: float) -> void:
	_lv = lv
	var cp := party(lv)
	if cp == null:
		return
	var slot := _slot(lv)
	if cp != _cp_bound:
		# A new journey or a load: the log already said what it said; speak only what comes after.
		_cp_bound = cp
		cp.recruit_gate = _gate
		_cursor = cp.banter_count(slot)
		_known.clear()
		_refresh_known(lv, cp, slot)
	_bind_deeds(lv)
	_bind_combat(lv)
	_remark_on_moment(lv, cp, slot)
	if _cursor < 0:
		_cursor = cp.banter_count(slot)
	if cp.banter_count(slot) > _cursor:
		var fresh := cp.banter_since(slot, _cursor)
		_cursor += fresh.size()
		for e: Dictionary in fresh:
			_voice(lv, slot, e)
	_heart_t -= dt
	if _heart_t <= 0.0:
		_heart_t = ValleyCompanionHeart.TICK_S
		friends.tick(lv, cp, slot)
		heart.tick(lv, cp, slot)
	_reconcile_departures(lv, cp, slot)
	_refresh_known(lv, cp, slot)
	_tick_leaving(lv, dt)
	_tick_fire(dt)
	_sync_t -= dt
	if _sync_t <= 0.0:
		_sync_t = SYNC_S
		_sync_candidates(lv, cp, slot)
	_pose_candidates(lv, dt)


# ------------------------------------------------------------------ the people waiting to be asked

func _sync_candidates(lv: Node, cp: CompanionParty, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_sync_candidates_q70(lv, cp, slot)
	ValleyLife.QE("valley_companion_life._sync_candidates", _qt)


func _sync_candidates_q70(lv: Node, cp: CompanionParty, slot: int) -> void:
	var root := _root_of(lv)
	var want := {}
	if not bool(lv.get(&"_in_dungeon")):
		for cid: String in _waiting(cp, slot):
			want[cid] = true
	var pc := lv.get(&"player_actor") as Node3D
	for cid: String in want.keys():
		# Cloud X A42: one with a house in the town sleeps in it; he does not go from beside the player who speaks to him.
		var stands := _cand.get(cid) as EncounterActor
		if ValleyHomes.sleeps_at_home(lv, cid) and (stands == null or not is_instance_valid(stands) or pc == null or stands.global_position.distance_to(pc.global_position) > HOMEWARD_M):
			want.erase(cid)
	for cid: String in _cand.keys():
		var a := _cand[cid] as EncounterActor
		if not want.has(cid) or a == null or not is_instance_valid(a):
			if a != null and is_instance_valid(a):
				a.queue_free()
			_cand.erase(cid)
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
	var _qt := ValleyLife.QB()
	var _qr: EncounterActor = _make_body_q70(root, cp, slot, cid, at)
	ValleyLife.QE("valley_companion_life._make_body", _qt)
	return _qr


func _make_body_q70(root: Node3D, cp: CompanionParty, slot: int, cid: String, at: Vector3) -> EncounterActor:
	var tpl: Dictionary = cp.catalog.get(cid, {})
	if tpl.is_empty():
		return null
	if _style == null:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var kit := WarBandData.companion_kit(String(tpl.get("weapon_family", "")))
	var seed_i := absi(int(tpl.get("person_id", 0)) % 1000003)
	var look: NpcLook = NpcAssembler.look_for({
		"person_seed": seed_i, "lineage_seed": seed_i / 3, "culture": &"hearthfolk", "role": &"guard",
		"wealth": &"common", "age_band": &"adult",
	}.merged(look_of(cid), true), {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
	var a := EncounterActor.new()
	a.name = "Waiting_%d_%s" % [slot, cid]
	a.encounter_id = "waiting:" + cid
	root.add_child(a)
	a.setup_fighter(NpcAssembler.build_rig_desc(look), _style, String(kit.get("archetype", "arming_sword")),
		String(kit.get("tier", "steel")), String(kit.get("shield", "")), AiData.key_id("companion_wait:%d:%s" % [slot, cid]))
	a.collision_layer = 0
	a.set_meta(&"companion_id", cid)
	var face: Vector3 = FlagonDoor.of(_lv).entry().get("door", Vector3.ZERO) if String(_cand_def(cid).get("place", "")) == "flagon" else Vector3.ZERO
	# By the inn they look out over the forecourt, not at the wall.
	var yaw := atan2(face.x - at.x, face.z - at.z)
	if face != Vector3.ZERO:
		var od: Vector3 = FlagonDoor.of(_lv).entry().get("out_dir", at - face)
		yaw = atan2(od.x, od.z)
	a.place(at, yaw)
	a.at_peace(true, true)
	a.encounter_tick(0.016)
	return a


var _pose_due := {}                    # companion id -> seconds since the last pose
var _pose_seen := {}                   # companion id -> whether the eye could see him at the last look


func _pose_candidates(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_pose_candidates_q70(lv, dt)
	ValleyLife.QE("valley_companion_life._pose_candidates", _qt)


func _pose_candidates_q70(lv: Node, dt: float) -> void:
	var cam: Camera3D = lv.get_viewport().get_camera_3d() if lv.is_inside_tree() else null
	var pa: Variant = lv.get(&"player_actor")
	var pp: Vector3 = (pa as Node3D).global_position if pa != null and is_instance_valid(pa) else Vector3.ZERO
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
	var _qt := ValleyLife.QB()
	var _qr: EncounterActor = candidate_body_q70(cid)
	ValleyLife.QE("valley_companion_life.candidate_body", _qt)
	return _qr


func candidate_body_q70(cid: String) -> EncounterActor:
	var a: Variant = _cand.get(cid, null)
	return a as EncounterActor if a != null and is_instance_valid(a) else null


# ------------------------------------------------------------------ recruiting

func _terms_text(cid: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _terms_text_q70(cid)
	ValleyLife.QE("valley_companion_life._terms_text", _qt)
	return _qr


func _terms_text_q70(cid: String) -> String:
	var tx := _line("candidates.%s.terms_text" % cid)
	return tx if tx != "" else _line("card.terms_none", ScreenWords.w("valley.companion_life.none_ask"))


func _terms(cid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _terms_q70(cid)
	ValleyLife.QE("valley_companion_life._terms", _qt)
	return _qr


func _terms_q70(cid: String) -> Dictionary:
	return _cand_def(cid).get("terms", {})


## Whether `slot`'s player has met `cid`'s terms other than the price (paid when they join): {ok, error, why}. error:
## clean_hands | lesson | deed | talk | min_standing; why is the reason in words, for the card.
func terms_status(lv: Node, cid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = terms_status_q70(lv, cid)
	ValleyLife.QE("valley_companion_life.terms_status", _qt)
	return _qr


func terms_status_q70(lv: Node, cid: String) -> Dictionary:
	var cp := party(lv)
	var slot := _slot(lv)
	var t := _terms(cid)
	var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid)) if cp != null else cid
	if bool(t.get("clean_hands", false)) and has_crime(lv, slot):
		return {"ok": false, "error": "clean_hands", "why": _line("refusals.clean_hands") % [nm, _line("refusals.clean_hands_line")]}
	if int(t.get("lesson", 0)) > 0 and lessons_taken(lv, slot) < int(t["lesson"]):
		return {"ok": false, "error": "lesson", "why": _line("candidates.%s.unmet" % [cid])}
	if (t.has("deed") or bool(t.get("talk", false))) and (cp == null or cp.terms_earned(slot, cid) == ""):
		return {"ok": false, "error": "deed" if t.has("deed") else "talk", "why": _line("candidates.%s.unmet" % [cid])}
	var need := int(t.get("min_standing", 0))
	if need > 0 and standing(lv, slot) < need:
		return {"ok": false, "error": "min_standing", "why": _line("refusals.min_standing") % [nm, standing(lv, slot), need]}
	return {"ok": true, "error": "", "why": ""}


func lessons_taken(lv: Node, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = lessons_taken_q70(lv, slot)
	ValleyLife.QE("valley_companion_life.lessons_taken", _qt)
	return _qr


func lessons_taken_q70(lv: Node, slot: int) -> int:
	var s := _session(lv)
	var l := ValleySkillLessons.of(s) if s != null else null
	return l.taken(slot) if l != null else 0


## CompanionParty.recruit_gate: a companion who waits in town joins only when asked in person (try_recruit, which
## checks the terms and takes the price) and never by another door.
func _gate(slot: int, cid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _gate_q70(slot, cid)
	ValleyLife.QE("valley_companion_life._gate", _qt)
	return _qr


func _gate_q70(slot: int, cid: String) -> Dictionary:
	if (_cand_def(cid).is_empty() and not ValleyFriends.is_resident(cid)) or (_asking == cid and slot == _slot(_lv)):
		return {"ok": true}
	return {"ok": false, "error": "ask_in_person"}


func _purse(lv: Node, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _purse_q70(lv, slot)
	ValleyLife.QE("valley_companion_life._purse", _qt)
	return _qr


func _purse_q70(lv: Node, slot: int) -> int:
	var s := _session(lv)
	var sf: Variant = s.get(&"surfaces") if s != null else null
	if sf == null or not bool((sf as Object).call(&"has_player", slot)):
		return 0
	var pu: Variant = s.get(&"purse")
	if pu != null:
		(pu as Object).call(&"reconcile", slot)
	return int((sf as Object).call(&"coin_of", slot))


## The one purse (as ValleyWarBand's hire): ValleySurfaces is debited, then every mirror and the player's Person.
func _debit(lv: Node, slot: int, cp_amt: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _debit_q70(lv, slot, cp_amt)
	ValleyLife.QE("valley_companion_life._debit", _qt)
	return _qr


func _debit_q70(lv: Node, slot: int, cp_amt: int) -> bool:
	var s := _session(lv)
	var sf: Variant = s.get(&"surfaces") if s != null else null
	if cp_amt <= 0:
		return true
	if sf == null or _purse(lv, slot) < cp_amt:
		return false
	(sf as Object).call(&"credit_coin", slot, -cp_amt)
	var pu: Variant = s.get(&"purse")
	if pu != null:
		(pu as Object).call(&"reconcile", slot)
	var dl: Variant = s.get(&"deeds")
	if dl != null and (dl as Object).has_method(&"reconcile_purse"):
		(dl as Object).call(&"reconcile_purse", slot)
	return true


## A crime of the slot's own on record: a ValleyDeeds crime it committed, or a Chronicle arson/raid.
func has_crime(lv: Node, slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_crime_q70(lv, slot)
	ValleyLife.QE("valley_companion_life.has_crime", _qt)
	return _qr


func has_crime_q70(lv: Node, slot: int) -> bool:
	var s := _session(lv)
	if s == null:
		return false
	var dl: Variant = s.get(&"deeds")
	if dl != null:
		for r_v: Variant in ((dl as Object).get(&"log") as Array):
			var r: Dictionary = r_v
			if int(r.get("slot", -1)) == slot and String(r.get("kind", "")) in CRIME_KINDS:
				return true
	var dh: Variant = s.get(&"deed_history")
	if dh is Array:
		for h_v: Variant in (dh as Array):
			if int((h_v as Dictionary).get("player_slot", -1)) == slot and String((h_v as Dictionary).get("deed", "")) in CRIME_CHRONICLE:
				return true
	return false


func standing(lv: Node, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = standing_q70(lv, slot)
	ValleyLife.QE("valley_companion_life.standing", _qt)
	return _qr


func standing_q70(lv: Node, slot: int) -> int:
	var s := _session(lv)
	if s == null:
		return 0
	var rv := ValleyRankVerbs.of(s)
	return int(rv.rep(slot).get("standing", 0)) if rv != null else 0


## Asks `cid` to join `slot`'s player. {ok, error, line}: error is party_full | walked_out | dead | clean_hands |
## min_standing | price | the model's own error.
func try_recruit(lv: Node, cid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = try_recruit_q70(lv, cid)
	ValleyLife.QE("valley_companion_life.try_recruit", _qt)
	return _qr


func try_recruit_q70(lv: Node, cid: String) -> Dictionary:
	var cp := party(lv)
	var slot := _slot(lv)
	var tpl: Dictionary = cp.catalog.get(cid, {}) if cp != null else {}
	var nm := String(tpl.get("name", cid))
	var r := _recruit_check(lv, cp, slot, cid, nm)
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
	r["companion_id"] = cid
	r["name"] = nm
	last_result = r
	_say(lv, slot, cid, nm, "recruit" if bool(r["ok"]) else "refusal", String(r.get("line", "")), candidate_body(cid))
	if bool(r["ok"]):
		# Taken on: one line of their own over their head (no second notice); talk opens after a deed (audit 1 item 7).
		var said := companion_line(lv, cid, "joined", true)
		if said != "":
			_bark_only(lv, slot, cid, nm, "joined", said)
	return r


## A line said aloud over `cid`'s head and kept in `spoken`, without a notice on the HUD.
func _bark_only(lv: Node, slot: int, cid: String, nm: String, kind: String, said: String) -> void:
	var _qt := ValleyLife.QB()
	_bark_only_q70(lv, slot, cid, nm, kind, said)
	ValleyLife.QE("valley_companion_life._bark_only", _qt)


func _bark_only_q70(lv: Node, slot: int, cid: String, nm: String, kind: String, said: String) -> void:
	spoken.append({"slot": slot, "cid": cid, "name": nm, "kind": kind, "line": _line("reaction_toast", "%s: \"%s\"") % [nm, said]})
	if slot != _slot(lv):
		return
	var a := _body_actor(lv, slot, cid)
	if a == null:
		a = candidate_body(cid)
	if a != null and is_instance_valid(a) and a.is_inside_tree():
		BarkLabel.spawn(a.get_parent(), a.global_position + Vector3(0.0, a.figure_height, 0.0), said, 3.0, 30, a.actor_id)
		WorldSound.utter(a, {"key": cid, "sex": String(look_of(cid).get("sex", "")), "node": weakref(a)}, said, a.global_position + Vector3.UP * 1.55)   # cloud AU


func _refusal_for(err: String, nm: String, cp: CompanionParty, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _refusal_for_q70(err, nm, cp, slot)
	ValleyLife.QE("valley_companion_life._refusal_for", _qt)
	return _qr


func _refusal_for_q70(err: String, nm: String, cp: CompanionParty, slot: int) -> String:
	match err:
		"party_full":
			return _line("refusals.party_full") % [nm, cp.get_party(slot).size()]
		"companion_walked_out_refuses_rejoin":
			return _line("refusals.walked_out") % nm
		"companion_dead_cannot_rejoin":
			return _line("refusals.dead")
		"ask_in_person":
			return _line("refusals.ask_in_person") % nm
	return ScreenWords.w("valley.companion_life.will_not_join_you", {"nm": nm, "err": err.replace("_", " ")})


func _recruit_check(lv: Node, cp: CompanionParty, slot: int, cid: String, nm: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _recruit_check_q70(lv, cp, slot, cid, nm)
	ValleyLife.QE("valley_companion_life._recruit_check", _qt)
	return _qr


func _recruit_check_q70(lv: Node, cp: CompanionParty, slot: int, cid: String, nm: String) -> Dictionary:
	if cp == null or not cp.has_slot(slot) or not cp.catalog.has(cid):
		return {"ok": false, "error": "unknown", "line": ""}
	var dep := cp.get_departed(slot)
	var st := String((dep.get(cid, {}) as Dictionary).get("status", ""))
	if st == "walked_out":
		return {"ok": false, "error": "walked_out", "line": _line("refusals.walked_out") % nm}
	if st == "dead":
		return {"ok": false, "error": "dead", "line": _line("refusals.dead")}
	# The party's cap first: CompanionParty.companion_cap (player.companion_cap), the model's own count.
	if cp.get_party(slot).size() >= cp.companion_cap:
		return {"ok": false, "error": "party_full", "line": _line("refusals.party_full") % [nm, cp.get_party(slot).size()]}
	var t: Dictionary = _cand_def(cid).get("terms", {})
	var ts := terms_status(lv, cid)
	if not bool(ts["ok"]):
		return {"ok": false, "error": String(ts["error"]), "line": String(ts["why"])}
	var price := int(t.get("price_cp", 0))
	if price > 0 and _purse(lv, slot) < price:
		return {"ok": false, "error": "price", "line": _line("refusals.price") % [nm, price, _purse(lv, slot)]}
	return {"ok": true}


## The new companion steps into the war band where they stood (WarBand muster: band member id == companion id).
func _join_band(lv: Node, cp: CompanionParty, slot: int, cid: String, nm: String) -> void:
	var _qt := ValleyLife.QB()
	_join_band_q70(lv, cp, slot, cid, nm)
	ValleyLife.QE("valley_companion_life._join_band", _qt)


func _join_band_q70(lv: Node, cp: CompanionParty, slot: int, cid: String, nm: String) -> void:
	var wb := ValleyWarBand.of(lv)
	var at := Vector3.INF
	var yaw := 0.0
	var a := candidate_body(cid)
	if a != null:
		at = a.global_position
		yaw = a.rotation.y
		a.queue_free()
	_cand.erase(cid)
	wb.muster_companions(slot)
	var b := wb.band()
	if b == null or b.member(slot, cid).is_empty():
		_say(lv, slot, cid, nm, "band_full", _line("refusals.band_full") % nm, null)
		return
	if at.is_finite():
		wb.spawn_member_at(slot, cid, at, yaw)
	_known[cid] = {"name": nm, "gear": ""}


func open_recruit_card(lv: Node, cid: String, notice: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	open_recruit_card_q70(lv, cid, notice)
	ValleyLife.QE("valley_companion_life.open_recruit_card", _qt)


func open_recruit_card_q70(lv: Node, cid: String, notice: Dictionary = {}) -> void:
	var cp := party(lv)
	var slot := _slot(lv)
	var tpl: Dictionary = cp.catalog.get(cid, {})
	var nm := String(tpl.get("name", cid))
	var price := int((_cand_def(cid).get("terms", {}) as Dictionary).get("price_cp", 0))
	var join_txt := (_line("card.join_paid") % [price, nm]) if price > 0 else (_line("card.join") % nm)
	# Join is open, and first, only when the terms are met; else it is last and shut, with the reason as its hint.
	var chk := _recruit_check(lv, cp, slot, cid, nm)
	var join := {"id": "join", "text": join_txt, "hint": "" if bool(chk.get("ok", false)) else String(chk.get("line", "")),
		"enabled": bool(chk.get("ok", false))}
	var leave := {"id": "leave", "text": _line("card.leave", ScreenWords.w("valley.land.leave")), "hint": "", "enabled": true}
	var choices: Array = [join, leave] if bool(join["enabled"]) else [leave, join]
	if not heart.met(cp, slot, cid).is_empty():          # they turned on him: that comes first (ValleyCompanionHeart)
		var rows := heart.met_rows(lv, cid)
		rows.append(leave)
		_present(lv, {"what": "met", "cid": cid}, {"title": nm, "subtitle": sentence(String(tpl.get("quirk", ""))), "body": heart.met_greeting(lv, cid),
			"facts": [{"k": ScreenWords.w("valley.companion_life.purse"), "v": VoiceWords.money(_purse(lv, slot))}], "notice": notice, "choices": rows, "show_hints": true, "realm_material": "manuscript"})
		return
	var tk: Dictionary = _cand_def(cid).get("talk", {})
	if not tk.is_empty() and cp.terms_earned(slot, cid) == "":
		choices.insert(0 if not bool(join["enabled"]) else 1, {"id": "hear", "text": String(tk.get("choice", ScreenWords.w("valley.companion_life.talk"))), "hint": "", "enabled": true})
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
	var _qt := ValleyLife.QB()
	open_talk_card_q70(lv, cid)
	ValleyLife.QE("valley_companion_life.open_talk_card", _qt)


func open_talk_card_q70(lv: Node, cid: String) -> void:
	var cp := party(lv)
	var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid))
	var tk: Dictionary = _cand_def(cid).get("talk", {})
	var choices: Array = []
	for a_v: Variant in tk.get("answers", []):
		var a: Dictionary = a_v
		choices.append({"id": "answer:" + String(a.get("id", "")), "text": String(a.get("text", "")), "hint": "", "enabled": true})
	choices.append({"id": "leave", "text": _line("card.leave", ScreenWords.w("valley.land.leave")), "hint": "", "enabled": true})
	_present(lv, {"what": "talk", "cid": cid}, {"title": _line("card.answer_title", "%s") % nm, "subtitle": "",
		"body": String(tk.get("question", "")), "facts": [], "notice": {}, "choices": choices, "show_hints": true,
		"realm_material": "manuscript"})


## The player's answer `aid` to `cid`'s question: the right one earns them (CompanionParty.earn_terms); they say so.
func answer_talk(lv: Node, cid: String, aid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = answer_talk_q70(lv, cid, aid)
	ValleyLife.QE("valley_companion_life.answer_talk", _qt)
	return _qr


func answer_talk_q70(lv: Node, cid: String, aid: String) -> Dictionary:
	var cp := party(lv)
	var slot := _slot(lv)
	var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid))
	for a_v: Variant in (_cand_def(cid).get("talk", {}) as Dictionary).get("answers", []):
		var a: Dictionary = a_v
		if String(a.get("id", "")) != aid:
			continue
		var earn := bool(a.get("earn", false))
		if earn:
			cp.earn_terms(slot, cid, "talk:" + aid)
		_say(lv, slot, cid, nm, "answer", String(a.get("line", "")), candidate_body(cid))
		return {"ok": true, "earned": earn, "line": String(a.get("line", ""))}
	return {"ok": false, "earned": false, "line": ""}


# ------------------------------------------------------------------ the companion's card

func _member(lv: Node, cid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _member_q70(lv, cid)
	ValleyLife.QE("valley_companion_life._member", _qt)
	return _qr


func _member_q70(lv: Node, cid: String) -> Dictionary:
	var cp := party(lv)
	return cp.get_companion(_slot(lv), cid) if cp != null else {}


func open_companion_card(lv: Node, cid: String, notice: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	open_companion_card_q70(lv, cid, notice)
	ValleyLife.QE("valley_companion_life.open_companion_card", _qt)


func open_companion_card_q70(lv: Node, cid: String, notice: Dictionary = {}) -> void:
	var m := _member(lv, cid)
	if m.is_empty():
		return
	var slot := _slot(lv)
	var gear: Dictionary = m.get("gear", {})
	var bm := _band(lv).member(slot, cid) if _band(lv) != null else {}
	var perk: Dictionary = m.get("loyalty_perk", {})
	var bond := "bond_locked"
	if bool(m.get("loyalty_perk_active", false)) or bool(perk.get("at_once", false)):
		bond = "bond_felt" if beside(ValleyWarBand.of(lv), slot, cid) else "bond_away"
	var camp := camp_check(lv)
	var facts: Array = [
		{"k": ScreenWords.w("valley.companion_life.approval"), "v": "%d (%s)" % [int(m["approval"]), String(m["tier"])]},
		{"k": ScreenWords.w("valley.companion_life.weapon"), "v": String(gear.get("name", "")) if not gear.is_empty() else ScreenWords.w("valley.companion_life.their_own", {"weapon_family": String(bm.get("archetype", m.get("weapon_family", ""))).replace("_", " ")})},
		{"k": ScreenWords.w("valley.companion_life.order"), "v": String(m.get("current_order", "follow")).replace("_", " ")},
		{"k": _line("card.bond", ScreenWords.w("valley.companion_life.bond")), "v": _line("card." + bond, "%s") % String(perk.get("name", ""))},
		{"k": _line("card.bond_gives", ScreenWords.w("valley.companion_life.what_it_gives")), "v": String(perk.get("desc", ""))},
	]
	var tick_ch: Variant = _session(lv).get(&"chronicle") if _session(lv) != null else null
	var falls := WarBand.falls_today(bm, int((tick_ch as Object).call(&"get_tick"))) if tick_ch != null else 0
	if falls > 0:
		facts.append({"k": _line("card.wounds", ""), "v": _line("card.wounds_%d" % mini(falls, 2), "")})
	var hist: Array = m.get("reaction_history", [])
	if not hist.is_empty():
		var last: Dictionary = hist.back()
		var dn := String(_line("deed_names." + cp_canon(lv, String(last["deed_kind"])), _line("deed_names.other", ScreenWords.w("valley.companion_life.what_you_did"))))
		var dv := int(last["delta"])
		facts.append({"k": _line("card.last_judged", ""), "v": _line("card.judged_up" if dv > 0 else ("card.judged_down" if dv < 0 else "card.judged_even"), "%s").format({"what": dn, "n": absi(dv)})})
	var trade_terms := friends.terms_words(lv, slot, cid)
	if trade_terms != "":
		facts.append({"k": ValleyFriends.word("words", "terms"), "v": trade_terms})
	facts.append_array(heart.card_facts(m, heart.wish(party(lv), slot), ValleyFriends._day(lv)))
	# Their first words about you wait for something you did (a deed they judged): until then there is nothing to say.
	var seen := not (m.get("reaction_history", []) as Array).is_empty()
	var choices: Array = [
		{"id": "talk", "text": _line("card.talk", ScreenWords.w("valley.companion_life.talk")), "hint": "" if seen else _line("card.talk_not_yet") % String(m["name"]), "enabled": seen},
		{"id": "gear", "text": _line("card.gear", ScreenWords.w("valley.companion_life.give_a_weapon")), "hint": "", "enabled": true},
		{"id": "follow", "text": _line("card.follow", ScreenWords.w("valley.companion_life.follow_me")), "hint": "", "enabled": true},
		{"id": "hold", "text": _line("card.hold", ScreenWords.w("valley.companion_life.hold_here")), "hint": "", "enabled": true},
		{"id": "camp", "text": _line("card.camp", ScreenWords.w("valley.companion_life.make_camp")), "hint": String(camp.get("why", "")), "enabled": bool(camp.get("ok", false))},
		{"id": "dismiss", "text": ScreenWords.put(_line("card.dismiss", ScreenWords.w("valley.companion_life.part_ways_with_s")), [String(m["name"])]), "hint": "", "enabled": true},
		{"id": "leave", "text": _line("card.leave", ScreenWords.w("valley.land.leave")), "hint": "", "enabled": true},
	]
	var own_rows := heart.card_choices(lv, slot, m)
	var stay_row := friends.stay_choice(lv, slot, cid)
	if not stay_row.is_empty():
		own_rows.append(stay_row)
	choices = own_rows + choices
	_present(lv, {"what": "companion", "cid": cid}, {"title": String(m["name"]), "subtitle": sentence(String(m.get("quirk", ""))),
		"body": String(m.get("last_bark", "")) if seen else _line("candidates.%s.accept" % [cid], ""), "facts": facts, "notice": notice, "choices": choices, "show_hints": true,
		"realm_material": "manuscript"})


func _weapons(lv: Node, slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _weapons_q70(lv, slot)
	ValleyLife.QE("valley_companion_life._weapons", _qt)
	return _qr


func _weapons_q70(lv: Node, slot: int) -> Array:
	var out: Array = []
	var s := _session(lv)
	var m9: Variant = s.get(&"m9_world") if s != null else null
	var led: ItemLedger = (m9 as Object).get(&"item_ledger") as ItemLedger if m9 != null else null
	if led == null or not led.is_slot_active(slot):
		return out
	var lent := {}
	var cp := party(lv)
	for m: Dictionary in cp.get_party(slot):
		var g: Dictionary = m.get("gear", {})
		if not g.is_empty():
			lent[int(g["item_id"])] = String(m["companion_id"])
	for it: ItemModel in led.list_items(slot):
		if it.template_kind == "weapon" and _melee.has(it.base_id) and not lent.has(it.item_id):
			out.append(it)
	return out


func _item_name(it: ItemModel) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _item_name_q70(it)
	ValleyLife.QE("valley_companion_life._item_name", _qt)
	return _qr


func _item_name_q70(it: ItemModel) -> String:
	if it.custom_name != "":
		return it.custom_name
	return it.display_name if it.display_name != "" else it.base_id


func open_gear_card(lv: Node, cid: String, notice: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	open_gear_card_q70(lv, cid, notice)
	ValleyLife.QE("valley_companion_life.open_gear_card", _qt)


func open_gear_card_q70(lv: Node, cid: String, notice: Dictionary = {}) -> void:
	var m := _member(lv, cid)
	if m.is_empty():
		return
	var slot := _slot(lv)
	var nm := String(m["name"])
	var choices: Array = []
	for it: ItemModel in _weapons(lv, slot):
		var row: Dictionary = _melee[it.base_id]
		var kit := gear_kit(String(m.get("weapon_family", "")), it)
		choices.append({"id": "lend:%d" % it.item_id, "text": _line("card.lend") % [nm.split(" ")[0], _item_name(it)],
			"hint": ScreenWords.w("valley.companion_life.strikes_for_their_own", {"family": String(row.get("family", "")), "attack_damage": "%.0f" % [float(kit["attack_damage"])], "attack_damage2": "%.0f" % [float(WarBandData.companion_kit(String(m.get("weapon_family", ""))).get("attack_damage", 13.0))]}), "enabled": true})
	var gear: Dictionary = m.get("gear", {})
	if not gear.is_empty():
		choices.append({"id": "take_back", "text": _line("card.take_back") % String(gear.get("name", "")), "hint": "", "enabled": true})
	if choices.is_empty():
		notice = {"title": "", "text": _line("card.no_weapons")} if notice.is_empty() else notice
	choices.append({"id": "back", "text": _line("card.back", ScreenWords.w("valley.companion_life.back")), "hint": "", "enabled": true})
	_present(lv, {"what": "gear", "cid": cid}, {"title": _line("card.gear_title") % nm, "subtitle": "",
		"body": "", "facts": [], "notice": notice, "choices": choices, "show_hints": true, "realm_material": "forge_iron"})


## The kit a companion fights with carrying `it` (a melee weapon of combat/weapons.json): its family's archetype in
## hand, damage scaled by the weapon's swing against the reference blade (20) and its quality, held within
## [0.75, 1.4] of the companion's own kit; armour pierce from the weapon (<= 0.4); poise by the weapon's poise.
func gear_kit(weapon_family: String, it: ItemModel) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = gear_kit_q70(weapon_family, it)
	ValleyLife.QE("valley_companion_life.gear_kit", _qt)
	return _qr


func gear_kit_q70(weapon_family: String, it: ItemModel) -> Dictionary:
	var base := WarBandData.companion_kit(weapon_family)
	var row: Dictionary = _melee.get(it.base_id, {})
	var swing := 0.0
	for v: Variant in (row.get("swing", {}) as Dictionary).values():
		swing += float(v)
	var stats: Dictionary = (it.craft_profile.get("stats", {}) as Dictionary) if it.craft_profile.get("stats") is Dictionary else {}
	var q := float(QUALITY_MULT.get(String(stats.get("band", "common")), 1.0))
	var bd := float(base.get("attack_damage", 13.0))
	var arch := WeaponMeshFactory.map_weapon_id_to_archetype(it.base_id, row)
	var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1))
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
	var _qt := ValleyLife.QB()
	_apply_kit_q70(lv, slot, cid, kit)
	ValleyLife.QE("valley_companion_life._apply_kit", _qt)


func _apply_kit_q70(lv: Node, slot: int, cid: String, kit: Dictionary) -> void:
	var b := _band(lv)
	var bm := b.member(slot, cid) if b != null else {}
	if bm.is_empty():
		return
	for k: String in ["archetype", "tier", "shield"]:
		bm[k] = String(kit.get(k, bm.get(k, "")))
	for k: String in ["attack_damage", "armor_pierce", "poise_damage"]:
		bm[k] = float(kit.get(k, bm.get(k, 0.0)))
	ValleyWarBand.of(lv).refit_body(slot, cid)


## Hands the ledger weapon `item_id` to `cid` (the item stays the player's; the companion carries it).
func lend_weapon(lv: Node, cid: String, item_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = lend_weapon_q70(lv, cid, item_id)
	ValleyLife.QE("valley_companion_life.lend_weapon", _qt)
	return _qr


func lend_weapon_q70(lv: Node, cid: String, item_id: int) -> Dictionary:
	var slot := _slot(lv)
	var cp := party(lv)
	var m := _member(lv, cid)
	var it: ItemModel = null
	for w: ItemModel in _weapons(lv, slot):
		if w.item_id == item_id:
			it = w
	if m.is_empty() or it == null:
		last_gear = {"ok": false, "error": "no such weapon to hand over"}
		return last_gear
	var kit := gear_kit(String(m.get("weapon_family", "")), it)
	var prev: Dictionary = m.get("gear", {})
	var r := cp.set_companion_gear(slot, cid, {"item_id": it.item_id, "base_id": it.base_id, "name": _item_name(it),
		"family": String(kit["family"]), "archetype": String(kit["archetype"])})
	if not bool(r.get("ok", false)):
		last_gear = r
		return r
	_apply_kit(lv, slot, cid, kit)
	var led: ItemLedger = _session(lv).get(&"m9_world").get(&"item_ledger") as ItemLedger
	if int((led.slot_state(slot).get("equipment", {}) as Dictionary).get("main_hand", 0)) == it.item_id:
		led.submit_command(slot, "unequip_item", {"equip_slot": "main_hand"})
	var nm := String(m["name"])
	_say(lv, slot, cid, nm, "gear", _line("gear.given") % [nm.split(" ")[0], _item_name(it)], null)
	last_gear = {"ok": true, "companion_id": cid, "item_id": it.item_id, "kit": kit, "previous": prev}
	return last_gear


func take_back_weapon(lv: Node, cid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = take_back_weapon_q70(lv, cid)
	ValleyLife.QE("valley_companion_life.take_back_weapon", _qt)
	return _qr


func take_back_weapon_q70(lv: Node, cid: String) -> Dictionary:
	var slot := _slot(lv)
	var cp := party(lv)
	var m := _member(lv, cid)
	var gear: Dictionary = m.get("gear", {})
	if m.is_empty() or gear.is_empty():
		return {"ok": false}
	cp.set_companion_gear(slot, cid, {})
	var kit := WarBandData.companion_kit(String(m.get("weapon_family", "")))
	_apply_kit(lv, slot, cid, kit)
	var nm := String(m["name"])
	_say(lv, slot, cid, nm, "gear", _line("gear.returned") % [nm.split(" ")[0], String(gear.get("name", ""))], null)
	last_gear = {"ok": true, "companion_id": cid, "returned": gear}
	return last_gear


# ------------------------------------------------------------------ camp

## Whether the party may camp here now: {ok, why}.
func camp_check(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = camp_check_q70(lv)
	ValleyLife.QE("valley_companion_life.camp_check", _qt)
	return _qr


func camp_check_q70(lv: Node) -> Dictionary:
	var cp := party(lv)
	var slot := _slot(lv)
	if cp == null or cp.get_party(slot).is_empty():
		return {"ok": false, "why": ""}
	if bool(lv.get(&"_in_dungeon")):
		return {"ok": false, "why": _line("card.camp_not_here")}
	var minute := FlagonDoor.valley_minute_of_day(lv)
	if minute < CAMP_FROM_MIN and minute >= CAMP_TO_MIN:
		return {"ok": false, "why": _line("card.camp_not_now")}
	var tick := _tick(lv)
	var day := tick / 1440
	var fresh := false
	for m: Dictionary in cp.get_party(slot):
		if int(m.get("last_camp_day", -1)) != day:
			fresh = true
	if not fresh:
		return {"ok": false, "why": _line("card.camp_done_today")}
	return {"ok": true, "why": ""}


func _tick(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_q70(lv)
	ValleyLife.QE("valley_companion_life._tick", _qt)
	return _qr


func _tick_q70(lv: Node) -> int:
	var s := _session(lv)
	var ch: Variant = s.get(&"chronicle") if s != null else null
	return maxi(0, int((ch as Object).call(&"get_tick"))) if ch != null else 0


## Lights a fire where the player stands and rests the party till first light (the valley's own clock).
func make_camp(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = make_camp_q70(lv)
	ValleyLife.QE("valley_companion_life.make_camp", _qt)
	return _qr


func make_camp_q70(lv: Node) -> Dictionary:
	var chk := camp_check(lv)
	if not bool(chk.get("ok", false)):
		last_camp = {"ok": false, "error": String(chk.get("why", ""))}
		return last_camp
	var cp := party(lv)
	var slot := _slot(lv)
	var pa := lv.get(&"player_actor") as Node3D
	var fwd := Vector3(sin(pa.rotation.y), 0.0, cos(pa.rotation.y)) if pa != null else Vector3.FORWARD
	var fp := (pa.global_position if pa != null else Vector3.ZERO) + fwd * 1.6
	fp.y = _ground(lv, fp.x, fp.z, fp.y)
	_light_fire(lv, fp)
	_say(lv, slot, "", "", "camp", _line("camp.lit"), null)
	var t0 := _tick(lv)
	var minute0 := FlagonDoor.valley_minute_of_day(lv)
	# The band rests: wounds mend and morale is restored, as WarBand's own campfire rest.
	var b := _band(lv)
	if b != null:
		for bm: Dictionary in b.living(slot):
			bm["hp"] = float(bm["max_hp"])
			var bd := ValleyWarBand.of(lv).body_of(slot, String(bm["id"]))
			var a := bd.get("actor") as EncounterActor
			if a != null and is_instance_valid(a):
				a.vitals.hp = float(bm["max_hp"])
		b.morale_restore(slot, String(WarBandData.morale().get("rest", "campfire_rest")))
	var by_fire := 0
	for m: Dictionary in cp.get_party(slot):
		if by_fire >= 2:
			break
		var c_id := String(m["companion_id"])
		var c_line := companion_line(lv, c_id, "camp", true)
		if c_line != "":
			_say(lv, slot, c_id, String(m["name"]), "camp_talk", _line("reaction_toast", "%s: \"%s\"") % [String(m["name"]), c_line], null, c_line)
			by_fire += 1
	var banter := cp.trigger_camp_banter(slot, t0) if cp.get_party(slot).size() >= 2 else {}
	if banter.is_empty():
		var only: Array = cp.get_party(slot)
		_say(lv, slot, String(only[0]["companion_id"]), String(only[0]["name"]), "camp", _line("camp.solo") % String(only[0]["name"]), null)
	var rest := cp.camp_rest(slot, t0, CAMP_NUDGE, CAMP_CEILING)
	var warmed: PackedStringArray = []
	for r: Dictionary in rest.get("rested", []):
		if int(r["delta"]) > 0:
			warmed.append(String(r["name"]).split(" ")[0])
	if not warmed.is_empty():
		_say(lv, slot, "", "", "camp", _line("camp.nudge") % ", ".join(warmed), null)
	last_camp = {"ok": true, "tick_before": t0, "minute_before": minute0, "banter": banter.get("banter", {}), "rest": rest, "fire": fp}
	heart.did(lv, slot, "Camp", "")  # l10n: ok (a deed's kind in the rules)
	last_camp["slept"] = ValleyOrientation.sleep_until_morning(lv, _camp_morning.bind(lv, last_camp))
	return last_camp


func _camp_morning(lv: Node, camp: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_camp_morning_q70(lv, camp)
	ValleyLife.QE("valley_companion_life._camp_morning", _qt)


func _camp_morning_q70(lv: Node, camp: Dictionary) -> void:
	_say(lv, _slot(lv), "", "", "camp", _line("camp.morning"), null)
	camp["tick_after"] = _tick(lv)
	camp["minute_after"] = FlagonDoor.valley_minute_of_day(lv)
	if lv.has_method(&"request_valley_autosave"):
		lv.call(&"request_valley_autosave", AutosaveManager.TRIGGER_SLEEP, ScreenWords.w("valley.companion_life.camp_with_the_party"), false)


func _light_fire(lv: Node, at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_light_fire_q70(lv, at)
	ValleyLife.QE("valley_companion_life._light_fire", _qt)


func _light_fire_q70(lv: Node, at: Vector3) -> void:
	var root := _root_of(lv)
	if _fire != null and is_instance_valid(_fire):
		_fire.queue_free()
	_fire = Node3D.new()
	_fire.name = "CampFire"
	root.add_child(_fire)
	_fire.global_position = at
	var f := VoxelFlame.new()
	f.size = 1.1
	f.position = Vector3(0.0, 0.05, 0.0)
	_fire.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.3)  # firelight, the same amber as the valley's other fires
	l.light_energy = 2.2
	l.omni_range = 7.0
	l.position = Vector3(0.0, 0.8, 0.0)
	_fire.add_child(l)
	_fire_t = FIRE_S


func _tick_fire(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_fire_q70(dt)
	ValleyLife.QE("valley_companion_life._tick_fire", _qt)


func _tick_fire_q70(dt: float) -> void:
	if _fire == null or not is_instance_valid(_fire):
		return
	_fire_t -= dt
	if _fire_t <= 0.0:
		_fire.queue_free()
		_fire = null


func fire_node() -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = fire_node_q70()
	ValleyLife.QE("valley_companion_life.fire_node", _qt)
	return _qr


func fire_node_q70() -> Node3D:
	return _fire if _fire != null and is_instance_valid(_fire) else null


# ------------------------------------------------------------------ cards

func _present(lv: Node, ctx: Dictionary, spec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_q70(lv, ctx, spec)
	ValleyLife.QE("valley_companion_life._present", _qt)


func _present_q70(lv: Node, ctx: Dictionary, spec: Dictionary) -> void:
	var root := _root_of(lv)
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CompanionCard"
		root.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_card_ctx = ctx
	_card.present(spec)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q70()
	ValleyLife.QE("valley_companion_life.close_card", _qt)


func close_card_q70() -> void:
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()


func _on_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q70()
	ValleyLife.QE("valley_companion_life._on_dismissed", _qt)


func _on_dismissed_q70() -> void:
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q70(id)
	ValleyLife.QE("valley_companion_life._on_choice", _qt)


func _on_choice_q70(id: String) -> void:
	var lv := _lv
	if lv == null or not is_instance_valid(lv):
		return
	var cid := String(_card_ctx.get("cid", ""))
	var what := String(_card_ctx.get("what", ""))
	if id == "leave" or id == "":
		close_card()
		return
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
	var _qt := ValleyLife.QB()
	_companion_choice_q70(lv, cid, id)
	ValleyLife.QE("valley_companion_life._companion_choice", _qt)


func _companion_choice_q70(lv: Node, cid: String, id: String) -> void:
	var slot := _slot(lv)
	var m := _member(lv, cid)
	if m.is_empty():
		close_card()
		return
	var nm := String(m["name"])
	if id.begins_with("wish_") or id.begins_with("grudge_"):
		var said := heart.choose(lv, slot, cid, id)
		open_companion_card(lv, cid, {"title": nm, "text": said} if said != "" else {})
		return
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
	var _qt := ValleyLife.QB()
	var _qr: String = talk_line_q70(lv, cid)
	ValleyLife.QE("valley_companion_life.talk_line", _qt)
	return _qr


func talk_line_q70(lv: Node, cid: String) -> String:
	if not has_judged(lv, cid):
		return ""
	var said := companion_line(lv, cid, situation(lv, cid), true)
	return _line("talk.said", "%s: \"%s\"") % [String(_member(lv, cid)["name"]), said] if said != "" else ""


## Whether `cid`, travelling with you, has judged a deed of yours yet (before that, talk is not open: audit 1 item 7).
func has_judged(lv: Node, cid: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_judged_q70(lv, cid)
	ValleyLife.QE("valley_companion_life.has_judged", _qt)
	return _qr


func has_judged_q70(lv: Node, cid: String) -> bool:
	var m := _member(lv, cid)
	return not m.is_empty() and not (m.get("reaction_history", []) as Array).is_empty()


## A valley deed of `rec`'s slot that a waiting companion's "deed" terms ask for ("Kind" or "Kind:subkind prefix")
## earns them, once; the player is told by name.
func _earn_by_deed(lv: Node, cp: CompanionParty, rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_earn_by_deed_q70(lv, cp, rec)
	ValleyLife.QE("valley_companion_life._earn_by_deed", _qt)


func _earn_by_deed_q70(lv: Node, cp: CompanionParty, rec: Dictionary) -> void:
	var slot := int(rec.get("slot", -1))
	if not cp.has_slot(slot):
		return
	var kind := String(rec.get("kind", ""))
	var sub := String(rec.get("subkind", ""))
	for cid: String in _waiting(cp, slot):
		var want: Variant = _terms(cid).get("deed", [])
		if not (want is Array) or cp.terms_earned(slot, cid) != "":
			continue
		if ValleyCompanionHeart.deed_fits(want, kind, sub) and cp.earn_terms(slot, cid, "deed:%s:%s" % [kind, sub]):
			var nm := String((cp.catalog.get(cid, {}) as Dictionary).get("name", cid))
			_say(lv, slot, cid, nm, "earned", _line("candidates.%s.earned" % [cid]), null)


func _bind_deeds(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_bind_deeds_q70(lv)
	ValleyLife.QE("valley_companion_life._bind_deeds", _qt)


func _bind_deeds_q70(lv: Node) -> void:
	var s := _session(lv)
	var dl: Variant = s.get(&"deeds") if s != null else null
	if dl == null or dl == _deeds_bound:
		return
	if _deeds_bound != null and is_instance_valid(_deeds_bound) and _deeds_bound.is_connected(&"deed_recorded", _on_deed):
		_deeds_bound.disconnect(&"deed_recorded", _on_deed)
	_deeds_bound = dl
	if (dl as Object).has_signal(&"deed_recorded"):
		(dl as Object).connect(&"deed_recorded", _on_deed)


## A valley deed of a slot (ValleyDeeds.record): its companions judge it (CompanionParty.apply_deed), unless it is
## a Chronicle signature deed ValleySession.perform_deed already put before them. Their words come from the log.
func _on_deed(rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_deed_q70(rec)
	ValleyLife.QE("valley_companion_life._on_deed", _qt)


func _on_deed_q70(rec: Dictionary) -> void:
	var lv := _lv
	if lv == null or not is_instance_valid(lv) or not bool(rec.get("ok", true)):
		return
	var cp := party(lv)
	var slot := int(rec.get("slot", -1))
	if cp == null or not cp.has_slot(slot):
		return
	_earn_by_deed(lv, cp, rec)
	if cp.get_party(slot).is_empty():
		return
	heart.saw(lv, slot, rec)
	heart.did(lv, slot, String(rec.get("kind", "")), String(rec.get("subkind", "")))
	var ck := String(rec.get("chronicle", ""))
	if ck in CHRONICLE_JUDGED and bool(rec.get("chronicle_ok", false)):
		return
	var kind := String(DEED_MAP.get(String(rec.get("kind", "")), ""))
	if kind == "" or cp.resolve_canonical_deed(kind) == "":
		return
	var tk := _tick(lv)
	var r := cp.apply_deed(slot, kind, 1.0, {"note": String(rec.get("subkind", "")), "tick": tk})
	var again: Array = r.get("repeats", [])
	var key := "%d:%s" % [slot, kind]
	if not again.is_empty() and int(_repeat_told.get(key, -1)) != tk / 1440:
		_repeat_told[key] = tk / 1440                # said once a day for a kind of deed
		_say(lv, slot, "", "", "repeat", _line("repeat_toast") % (String(again[0]) if again.size() == 1 else _line("repeat_all", ScreenWords.w("valley.companion_life.your_companions"))), null)


var _repeat_told: Dictionary = {}       # "slot:kind" -> the day it was said that such a deed counts once a day


# ------------------------------------------------------------------ the bond (docs/cloud/x/LIFE_GAPS.md, plan 1)

## Whether `cid` walks in `slot`'s band, is on their feet and stands within `reach_m` of the slot's player.
static func beside(wb: ValleyWarBand, slot: int, cid: String, reach_m := BOND_REACH_M) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = beside_q70(wb, slot, cid, reach_m)
	ValleyLife.QE("valley_companion_life.beside", _qt)
	return _qr


static func beside_q70(wb: ValleyWarBand, slot: int, cid: String, reach_m := BOND_REACH_M) -> bool:
	if wb == null or bool(wb.host.get(&"_in_dungeon")):          # nobody follows underground
		return false
	var b := wb.band()
	var m := b.member(slot, cid) if b != null else {}
	var lead := wb.leader(slot)
	var bd := wb.body_of(slot, cid)
	var a := bd.get("actor") as EncounterActor
	if m.is_empty() or not bool(m.get("alive", true)) or bool(m.get("down", false)) or lead == null or a == null or not is_instance_valid(a):
		return false
	return not a.is_down() and not a.dead and float(bd.get("corpse_t", -1.0)) <= 0.0 and a.global_position.distance_to(lead.global_position) <= reach_m


## `mods` (RigActor.skill_mods, {} for an untrained hand) with what the loyal companions beside `slot`'s player give:
## poise_mult and draw_mult within WeaponSkills.FELT_CAPS; block_stamina_mult, poise_taken_mult, stamina_regen_mult and
## backstab_mult read by RigActor and DungeonFight; loot_coin_mult by loot_coin. Each perk is one person's and an oath
## notable's only adds poise, so the party's cap bounds the rest. The same `mods` when nobody's bond is felt.
static func bond_mods(cp: CompanionParty, wb: ValleyWarBand, slot: int, mods: Dictionary, reach_m := BOND_REACH_M) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = bond_mods_q70(cp, wb, slot, mods, reach_m)
	ValleyLife.QE("valley_companion_life.bond_mods", _qt)
	return _qr


static func bond_mods_q70(cp: CompanionParty, wb: ValleyWarBand, slot: int, mods: Dictionary, reach_m := BOND_REACH_M) -> Dictionary:
	if cp == null or wb == null:
		return mods
	var out := mods
	var caps := WeaponSkills.FELT_CAPS
	var fam := String(mods.get("family", ""))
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
	return out


## Coin found on a body or in a hoard, with a loyal cutpurse beside `slot`'s player.
static func loot_coin(lv: Node, slot: int, found: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = loot_coin_q70(lv, slot, found)
	ValleyLife.QE("valley_companion_life.loot_coin", _qt)
	return _qr


static func loot_coin_q70(lv: Node, slot: int, found: int) -> int:
	var s: Variant = lv.get(&"session") if lv != null else null
	var pr: Variant = (s as Object).get(&"progression") if s != null and is_instance_valid(s) else null
	if pr == null or found <= 0:
		return found
	var wb := lv.get_node_or_null(ValleyWarBand.NODE_NAME) as ValleyWarBand
	return roundi(float(found) * float(bond_mods((pr as Object).get(&"companion_party"), wb, slot, {}).get("loot_coin_mult", 1.0)))


func _body_actor(lv: Node, slot: int, cid: String) -> EncounterActor:
	var _qt := ValleyLife.QB()
	var _qr: EncounterActor = _body_actor_q70(lv, slot, cid)
	ValleyLife.QE("valley_companion_life._body_actor", _qt)
	return _qr


func _body_actor_q70(lv: Node, slot: int, cid: String) -> EncounterActor:
	var bd := ValleyWarBand.of(lv).body_of(slot, cid)
	var a := bd.get("actor") as EncounterActor
	return a if a != null and is_instance_valid(a) else null


func _voice(lv: Node, slot: int, e: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_voice_q70(lv, slot, e)
	ValleyLife.QE("valley_companion_life._voice", _qt)


func _voice_q70(lv: Node, slot: int, e: Dictionary) -> void:
	var kind := String(e.get("kind", ""))
	var cid := String(e.get("companion_id", ""))
	var nm := String(e.get("speaker", ""))
	var line := String(e.get("line", ""))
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
	var _qt := ValleyLife.QB()
	_reconcile_departures_q70(lv, cp, slot)
	ValleyLife.QE("valley_companion_life._reconcile_departures", _qt)


func _reconcile_departures_q70(lv: Node, cp: CompanionParty, slot: int) -> void:
	var b := _band(lv)
	if b == null or cp == null:
		return
	var dep := cp.get_departed(slot)
	var wb := ValleyWarBand.of(lv)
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
	for cid: String in _known.keys():
		if cp.get_companion(slot, cid).is_empty():
			_known.erase(cid)


func _refresh_known(lv: Node, cp: CompanionParty, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_refresh_known_q70(lv, cp, slot)
	ValleyLife.QE("valley_companion_life._refresh_known", _qt)


func _refresh_known_q70(lv: Node, cp: CompanionParty, slot: int) -> void:
	for m: Dictionary in cp.get_party(slot):
		_known[String(m["companion_id"])] = {"name": String(m["name"]), "gear": String((m.get("gear", {}) as Dictionary).get("name", ""))}


func _tick_leaving(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_leaving_q70(lv, dt)
	ValleyLife.QE("valley_companion_life._tick_leaving", _qt)


func _tick_leaving_q70(lv: Node, dt: float) -> void:
	if _leaving.is_empty():
		return
	var pa: Variant = lv.get(&"player_actor")
	var pp: Vector3 = (pa as Node3D).global_position if pa != null and is_instance_valid(pa) else Vector3.ZERO
	var keep: Array = []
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
	_leaving = keep


func leaving_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = leaving_count_q70()
	ValleyLife.QE("valley_companion_life.leaving_count", _qt)
	return _qr


func leaving_count_q70() -> int:
	return _leaving.size()


# ------------------------------------------------------------------ what they say

## The session's LineMemory (or this provider's own, without a session).
func memory(lv: Node) -> LineMemory:
	var _qt := ValleyLife.QB()
	var _qr: LineMemory = memory_q70(lv)
	ValleyLife.QE("valley_companion_life.memory", _qt)
	return _qr


func memory_q70(lv: Node) -> LineMemory:
	var m := LineMemory.of(_session(lv))
	if m != null:
		return m
	if _own_memory == null:
		_own_memory = LineMemory.new()
	return _own_memory


## The lines of `cid` for `sit` (companion_life.json lines; a Chronicle notable speaks the "_any" lines).
func lines_for(cid: String, sit: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = lines_for_q70(cid, sit)
	ValleyLife.QE("valley_companion_life.lines_for", _qt)
	return _qr


func lines_for_q70(cid: String, sit: String) -> Array:
	var all: Dictionary = doc.get("lines", {})
	var own: Dictionary = all.get(cid, all.get("_any", {}))
	var voice := voice_of(_lv, cid)
	if voice.begins_with(ValleyFriends.PREFIX):
		own = ValleyFriends.sec("voices").get(voice, own)
	var a: Array = own.get(sit, [])
	if a.is_empty():
		a = (all.get("_any", {}) as Dictionary).get(sit, [])
	return a


## A quirk as a line under a name ("capitalize" made a title of it: "Keeps A Battered Vow Book").
static func sentence(t: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = sentence_q70(t)
	ValleyLife.QE("valley_companion_life.sentence", _qt)
	return _qr


static func sentence_q70(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## Whose pool of words `cid` speaks from: their own, their trade's (a resident asked along), or anybody's. What was heard
## is remembered by the pool, so two who share one never say the same line in a day.
func voice_of(lv: Node, cid: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = voice_of_q70(lv, cid)
	ValleyLife.QE("valley_companion_life.voice_of", _qt)
	return _qr


func voice_of_q70(lv: Node, cid: String) -> String:
	if (doc.get("lines", {}) as Dictionary).has(cid):
		return cid
	var cp := party(lv)
	return String((cp.catalog.get(cid, {}) as Dictionary).get("voice", "_any")) if cp != null else "_any"


## A deed's canonical kind ("deed.Theft"), for its name on the card.
func cp_canon(lv: Node, deed_kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = cp_canon_q70(lv, deed_kind)
	ValleyLife.QE("valley_companion_life.cp_canon", _qt)
	return _qr


func cp_canon_q70(lv: Node, deed_kind: String) -> String:
	var cp := party(lv)
	return cp.resolve_canonical_deed(deed_kind).replace("deed.", "") if cp != null else ""


## good or cruel for a deed kind (CompanionParty's judgement through a kind and honest soul); "" when neither.
func deed_nature(lv: Node, deed_kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = deed_nature_q70(lv, deed_kind)
	ValleyLife.QE("valley_companion_life.deed_nature", _qt)
	return _qr


func deed_nature_q70(lv: Node, deed_kind: String) -> String:
	var cp := party(lv)
	if cp == null or deed_kind == "" or cp.resolve_canonical_deed(deed_kind) == "":
		return ""
	var d := int(cp._compute_approval_delta(deed_kind, NATURE_JUDGE, 1.0).get("delta", 0))
	return "good" if d > 0 else ("cruel" if d < 0 else "")


## What `cid` would talk about now: what just happened (taken on, a deed, a fight) for SITUATION_MIN game minutes,
## else the camp fire at night, the rain, the night, or the road.
func situation(lv: Node, cid: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = situation_q70(lv, cid)
	ValleyLife.QE("valley_companion_life.situation", _qt)
	return _qr


func situation_q70(lv: Node, cid: String) -> String:
	var slot := _slot(lv)
	var now := _tick(lv)
	var r: Dictionary = _recent.get(slot, {})
	var jt := int((_joined.get(slot, {}) as Dictionary).get(cid, -(1 << 40)))
	var rt := int(r.get("tick", -(1 << 40))) if String(r.get("cid", "")) in ["", cid] else -(1 << 40)
	if now - maxi(jt, rt) <= SITUATION_MIN:
		return "joined" if jt > rt else String(r["kind"])
	var tags := LineMemory.moment_of(lv)
	if _fire != null and is_instance_valid(_fire) and ("night" in tags or "dusk" in tags):
		return "camp"
	if "rain" in tags or "snow" in tags:
		return "rain"
	if "night" in tags:
		return "night"
	return "road"


## One line `cid` says about `sit`, not heard today by the local player: chosen by the moment (weather, hour) and
## the companion's mood. "" when there are no lines.
func companion_line(lv: Node, cid: String, sit: String, quiet_when_spent := false) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = companion_line_q70(lv, cid, sit, quiet_when_spent)
	ValleyLife.QE("valley_companion_life.companion_line", _qt)
	return _qr


func companion_line_q70(lv: Node, cid: String, sit: String, quiet_when_spent := false) -> String:
	var slot := _slot(lv)
	var tags := LineMemory.moment_of(lv)
	var m := _member(lv, cid)
	if not m.is_empty():
		tags.append(String(m.get("tier", "neutral")))
	tags.append(sit)
	var pool := lines_for(cid, sit)
	var ctx := {"tags": tags, "speaker": cid.hash(), "quiet_when_spent": quiet_when_spent}
	var voice := voice_of(lv, cid)
	var r := memory(lv).pick(slot, "companion.%s.%s" % [voice, sit], pool, ctx)
	if r.is_empty() and quiet_when_spent and sit != "road":
		r = memory(lv).pick(slot, "companion.%s.road" % [voice], lines_for(cid, "road"), ctx)   # the moment is spent: the road
	return String(r.get("text", ""))


func _bind_combat(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_bind_combat_q70(lv)
	ValleyLife.QE("valley_companion_life._bind_combat", _qt)


func _bind_combat_q70(lv: Node) -> void:
	var ce: Variant = lv.get(&"combat_encounters")
	if ce == null or not is_instance_valid(ce) or ce == _combat_bound:
		return
	_combat_bound = ce
	if (ce as Object).has_signal(&"combat_hit") and not (ce as Object).is_connected(&"combat_hit", _on_combat_hit):
		(ce as Object).connect(&"combat_hit", _on_combat_hit)


## A blow in a fight: for a while after, the party talks of the fight.
func _on_combat_hit(_info: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_combat_hit_q70(_info)
	ValleyLife.QE("valley_companion_life._on_combat_hit", _qt)


func _on_combat_hit_q70(_info: Dictionary) -> void:
	var lv := _lv
	if lv == null or not is_instance_valid(lv):
		return
	var cp := party(lv)
	if cp == null or cp.get_party(_slot(lv)).is_empty():
		return
	_recent[_slot(lv)] = {"kind": "fight", "tick": _tick(lv), "cid": ""}


## When the rain sets in or night falls, one of the party says so (in turn, from their own lines).
func _remark_on_moment(lv: Node, cp: CompanionParty, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_remark_on_moment_q70(lv, cp, slot)
	ValleyLife.QE("valley_companion_life._remark_on_moment", _qt)


func _remark_on_moment_q70(lv: Node, cp: CompanionParty, slot: int) -> void:
	var party_now := cp.get_party(slot)
	if party_now.is_empty():
		_moment.erase(slot)
		return
	var tags := LineMemory.moment_of(lv)
	var key := ("rain" if ("rain" in tags or "snow" in tags) else "dry") + ("/night" if "night" in tags else "/day")
	var was := String(_moment.get(slot, ""))
	_moment[slot] = key
	if was == "" or was == key:
		return
	var sit := ""
	if key.begins_with("rain") and not was.begins_with("rain"):
		sit = "rain"
	elif key.ends_with("/night") and not was.ends_with("/night"):
		sit = "night"
	if sit == "":
		return
	var m: Dictionary = party_now[posmod(spoken.size(), party_now.size())]
	var c_id := String(m["companion_id"])
	var said := companion_line(lv, c_id, sit, true)
	if said != "":
		_say(lv, slot, c_id, String(m["name"]), sit, _line("reaction_toast", "%s: \"%s\"") % [String(m["name"]), said], null, said)


# ------------------------------------------------------------------ words

## One line said: a bark over `actor` (or the speaker's band body) when there is one, and a toast; kept in `spoken`.
func _say(lv: Node, slot: int, cid: String, nm: String, kind: String, toast: String, actor: EncounterActor, bark := "") -> void:
	var _qt := ValleyLife.QB()
	_say_q70(lv, slot, cid, nm, kind, toast, actor, bark)
	ValleyLife.QE("valley_companion_life._say", _qt)


func _say_q70(lv: Node, slot: int, cid: String, nm: String, kind: String, toast: String, actor: EncounterActor, bark := "") -> void:
	if toast == "":
		return
	spoken.append({"slot": slot, "cid": cid, "name": nm, "kind": kind, "line": toast})
	if spoken.size() > 256:
		spoken = spoken.slice(128)
	if slot != _slot(lv):
		return
	var a := actor
	if a == null and cid != "":
		a = _body_actor(lv, slot, cid)
	if a != null and is_instance_valid(a) and a.is_inside_tree():
		BarkLabel.spawn(a.get_parent(), a.global_position + Vector3(0.0, a.figure_height, 0.0), bark if bark != "" else toast, 3.0, 30, a.actor_id)
		if bark != "":
			WorldSound.utter(a, {"key": cid if cid != "" else nm, "sex": String(look_of(cid).get("sex", "")), "node": weakref(a)}, bark, a.global_position + Vector3.UP * 1.55)   # cloud AU
	var h: Variant = lv.get(&"hud")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", toast)
