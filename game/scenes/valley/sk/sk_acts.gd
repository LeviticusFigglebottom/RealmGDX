class_name SkActs
extends Node
## Cloud SK: the acts the skill trees open (docs/cloud/sk/ACTS.md) that answer to a key the player already has. One node
## under LivingValley (`of`), for its own player slot; no key of its own, no saved state, no RNG. Without the perk each
## key does exactly what it did.
##
##   the shove key, on foot (RigActor.shove_host, on the shove's own active frame; the shove's stamina is the price):
##     bare hands  unarmed.act_strip         a man who is reeling: his weapon comes into your hand
##                 unarmed.act_dirty         a man who is reeling is kicked back; another, over soft ground, gets dirt in
##                                           his eyes (SkFoeActs.BLIND_S)
##     a sword     blade.act_bind            the man you have just parried (the riposte window): his weapon is wrenched
##                                           out of his hand and lies on the ground; the window is spent on it
##   the shove key, in the saddle            riding.act_ride_down     she shoulders the man before her to the ground
##   the guard key, a polearm, standing still  polearm.act_set_point  who walks onto the point is struck and stopped
##   an arrow at full draw, crouched         ranged.act_pin           it goes through his foot: he stands where he is
##   the steal key, crouched, in the street  roguery.act_purse    his hand in a purse is never felt (ValleyThiefLife.odds)
##   the interact key by a fallen band member  medicine.act_dress  a dressing from the pack stands him up
##   the cast key with the Will gone         elements.act_blood   his own blood pays (ValleySpellCaster.sk_blood)
##   a heavy blow with an axe or a mace      heavy.act_split          a raised shield is split for good (read by
##                                           ValleyCombatEncounters.apply_player_melee_hit through SkWeaponFx)
##
## Only the open world's fighters answer (ValleyCombatEncounters: the crag, the road, a battle, Ser Aldric's bouts); the
## barrow's dead and the wild's beasts do not carry these records and the shove passes them by, as it always did.

signal acted(act: StringName, info: Dictionary)

const NODE_NAME := "SkActs"
const HAND_REACH_M := 1.35
const DIRT_REACH_M := 2.4
const HAND_ARC_COS := 0.6
const SOFT: Array[StringName] = [&"turf", &"dirt"]
## The set point: how far off the body it stands, how still he must be, what a man running onto it costs his arms.
const POINT_M := 2.0
const POINT_COS := 0.82
const POINT_SET_S := 0.3
const POINT_STILL_MPS := 0.6
const POINT_STAMINA := 10.0
const POINT_HARM := 0.8
const PIN_DRAW := 0.95
const PIN_STAMINA := 12.0
## Riding a man down: how fast she must go, what it costs her, and what it does.
const RIDE_MIN_MPS := 3.0
const RIDE_REACH_M := 2.8
const RIDE_STAMINA := 18.0
const RIDE_AGAIN_S := 2.5
const RIDE_REEL_S := 1.8
const RIDE_BACK_M := 1.6
const RIDE_HARM := 14.0
const DRESS_REACH_M := 2.0
const BLOOD_LEAVES := 15.0
const POLEARMS: Array[String] = ["ash_spear", "halberd", "lucerne_warhammer"]

var host: Node = null
var last: Dictionary = {}            # the last act tried: {act, ok, why, target_id, ...}
var done: Dictionary = {}            # act -> how often it worked (tests, the soak)
var _swing := -1
var _point_t := 0.0
var _dist: Dictionary = {}           # foe id -> metres last tick, while the point is set
var _ride_at := -1000.0
var _clock := 0.0
var _prompt_own := false
var _prompt_last := ""


static func of(p_host: Node) -> SkActs:
	var zzt := Time.get_ticks_usec()
	if p_host == null:
		return null
	zzt = LoadTrace.zz(zzt, "sk_acts.gd of:68")
	var n := p_host.get_node_or_null(NODE_NAME) as SkActs
	zzt = LoadTrace.zz(zzt, "sk_acts.gd of:69")
	if n == null:
		n = SkActs.new()
		n.name = NODE_NAME
		n.host = p_host
		p_host.add_child(n)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd of:74")
	return n


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return SkWeaponFx.slot_of(host, -1)


func knows(key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return knows_it(host, _slot(), key)


static func knows_it(p_host: Object, slot: int, key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var b := SkWeaponFx.book(p_host)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd knows_it:87")
	return b != null and b.fx(slot, key) >= 1.0


## An act's words out of the theme's skill files (`lines`), with `args` filled in; "" when there are none.
static func words(session: Object, id: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var b := LoreSk.book(session)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd words:93")
	var t := b.line(id) if b != null else id
	zzt = LoadTrace.zz(zzt, "sk_acts.gd words:94")
	return VoiceWords.fill(t, args) if t != id else ""


## Whether `slot` of a session has chosen the act `key` (cards and rules that have a session and no scene).
static func has_act(session: Object, slot: int, key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var b := LoreSk.book(session)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd has_act:100")
	return b != null and b.fx(slot, key) >= 1.0


func _actor() -> RigActor:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.call(&"fight_actor", _slot()) if host != null and host.has_method(&"fight_actor") else null
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _actor:105")
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


## The open world's fighters, when they are whom he is fighting (not below ground, not the wild's beasts).
func _enc() -> ValleyCombatEncounters:
	var zzt := Time.get_ticks_usec()
	var f: Variant = host.call(&"fight_foes", _slot()) if host != null and host.has_method(&"fight_foes") else null
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _enc:111")
	return f as ValleyCombatEncounters if f is ValleyCombatEncounters else null


func _say(line_id: String, args: Array = []) -> void:
	var zzt := Time.get_ticks_usec()
	var b := SkWeaponFx.book(host)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _say:116")
	var t := b.line(line_id) if b != null else ""
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _say:117")
	if t == "" or t == line_id:
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _say:119")
	last["said"] = t
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _say:120")
	var h: Variant = host.get(&"hud")
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _say:121")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", t % args if not args.is_empty() else t)


func _report(act: StringName, ok: bool, id: String, why := "") -> bool:
	var zzt := Time.get_ticks_usec()
	last = {"act": String(act), "ok": ok, "target_id": id, "why": "" if ok else why}
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _report:127")
	if ok:
		done[String(act)] = int(done.get(String(act), 0)) + 1
		acted.emit(act, last)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _report:130")
	_say("act.%s%s" % [act, "" if ok else "." + why])
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _report:131")
	return ok


func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_clock += dt
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _physics_process:136")
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _physics_process:137")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _physics_process:139")
	if not a.shove_host.is_valid():
		a.shove_host = _on_shove
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _physics_process:141")
	var enc := host.get(&"combat_encounters") as ValleyCombatEncounters
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _physics_process:142")
	if enc != null and not enc.combat_hit.is_connected(_on_hit):
		enc.combat_hit.connect(_on_hit)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _physics_process:144")
	var sp: Variant = host.get(&"_spells")
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _physics_process:145")
	if sp != null and is_instance_valid(sp) and not (sp.blood_fn as Callable).is_valid():
		sp.blood_fn = _pay_blood
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _physics_process:147")
	_hold_point(a, dt)


func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not host.has_method(&"interact_target"):
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _process:153")
	var m := _to_dress()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _process:154")
	var txt := "[@interact] %s" % words(host.get(&"session"), "act.medicine.dress.prompt", {"name": String(m.get("name", ""))}) if not m.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _process:155")
	_prompt_own = ValleyKeyGate.put_words(host, txt, _prompt_last, _prompt_own)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _process:156")
	_prompt_last = txt


# ------------------------------------------------------------------ keys the acts answer (a child hears them first)

func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not is_inside_tree() or bool(host.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _unhandled_input:164")
	if (host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode"))) \
			or (host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open"))):
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _unhandled_input:167")
	if event.is_action_pressed(&"interact", false, true) and not _to_dress().is_empty():
		dress_member()
		get_viewport().set_input_as_handled()


## The fallen member of the slot's band within arm's reach whom he may bind up now ({} without the act or a dressing).
func _to_dress() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not knows("medicine.act_dress"):
		return {}
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _to_dress:176")
	var wb := host.get_node_or_null(^"ValleyWarBand") as ValleyWarBand
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _to_dress:177")
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _to_dress:178")
	return wb.downed_near(_slot(), a.global_position, DRESS_REACH_M) if wb != null and a != null and not a.is_riding() and not a.is_down() else {}


## Binds him up: a dressing from the pack, and he is on his feet now.
func dress_member() -> bool:
	var zzt := Time.get_ticks_usec()
	var m := _to_dress()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd dress_member:184")
	if m.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "sk_acts.gd dress_member:186")
	var g := PlayerGear.of(host.get(&"session"), _slot())
	zzt = LoadTrace.zz(zzt, "sk_acts.gd dress_member:187")
	var cloth: ItemModel = null
	zzt = LoadTrace.zz(zzt, "sk_acts.gd dress_member:188")
	for it: ItemModel in (g.ledger.list_items(_slot()) if g != null and g.active() else []):
		if GearCatalog.use_of(it) == "bind" and not g.ledger.is_away(_slot(), it.item_id):
			cloth = it
			break
	zzt = LoadTrace.zz(zzt, "sk_acts.gd dress_member:192")
	if cloth == null:
		return _report(&"medicine.dress", false, String(m["id"]), "none")
	zzt = LoadTrace.zz(zzt, "sk_acts.gd dress_member:194")
	if not bool(g.use_item(cloth.item_id).get("ok", false)):
		return false
	zzt = LoadTrace.zz(zzt, "sk_acts.gd dress_member:196")
	(host.get_node(^"ValleyWarBand") as ValleyWarBand).stand_member(_slot(), String(m["id"]))
	zzt = LoadTrace.zz(zzt, "sk_acts.gd dress_member:197")
	return _report(&"medicine.dress", true, String(m["id"]))


## Blood for a spell the Will will not pay (ValleySpellCaster.sk_blood): never below BLOOD_LEAVES of his health.
func _pay_blood(slot: int, hp: float, pay: bool) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _pay_blood:203")
	if a == null or slot != _slot() or a.is_down() or a.vitals.hp - hp < BLOOD_LEAVES:
		return false
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _pay_blood:205")
	if pay:
		a.vitals.hp -= hp
		_report(&"elements.blood", true, "")
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _pay_blood:208")
	return true


## A heavy blow that split a shield (ValleyCombatEncounters did it): told as the other acts are.
func _on_hit(hit: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if bool((hit.get("sk", {}) as Dictionary).get("shield_split", false)):
		_report(&"heavy.split", true, String(hit.get("target_id", "")))


# ------------------------------------------------------------------ the shove key, on foot

func _pick(reach: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fight: Variant = host.call(&"dungeon_fight") if host.has_method(&"dungeon_fight") else null
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _pick:221")
	return (fight as DungeonFight).pick_target(_slot(), reach, HAND_ARC_COS) if fight is DungeonFight else {}


## RigActor._combat calls it on every active frame of a shove; each shove acts once.
func _on_shove(a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	if a != _actor() or a.fsm.swing_id == _swing:
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _on_shove:228")
	_swing = a.fsm.swing_id
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _on_shove:229")
	hand_act(SkWeaponFx.family_in_hand(host, _slot()))


## What the hand does (`family`: the skill of what is in it). True when something was done.
func hand_act(family: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var enc := _enc()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd hand_act:235")
	if enc == null:
		return false
	zzt = LoadTrace.zz(zzt, "sk_acts.gd hand_act:237")
	match family:
		"blade":
			return _bind(enc) if knows("blade.act_bind") else false
		"unarmed":
			var strip := knows("unarmed.act_strip")
			var dirty := knows("unarmed.act_dirty")
			if not strip and not dirty:
				return false
			var near := _pick(HAND_REACH_M)
			var f := SkFoeActs.rec(enc, String(near.get("id", "")))
			if strip and SkFoeActs.reeling(f) and SkFoeActs.armed(f):
				return _strip(enc, f)
			if not dirty:
				return false
			if SkFoeActs.reeling(f):
				return _report(&"unarmed.kick", SkFoeActs.kick(enc, f, (f["pos"] as Vector3) - _actor().global_position), String(f["id"]), "again")
			var far := _pick(DIRT_REACH_M)
			f = SkFoeActs.rec(enc, String(far.get("id", "")))
			if not SkFoeActs.man(f):
				return false
			if not SOFT.has(ground_kind()):
				return _report(&"unarmed.dirt", false, String(f["id"]), "hard")
			return _report(&"unarmed.dirt", SkFoeActs.throw_dirt(enc, f), String(f["id"]), "again")
	zzt = LoadTrace.zz(zzt, "sk_acts.gd hand_act:260")
	return false


## What he stands on, as the horse's hooves know it (ValleyMounts.ground_kind: the valley's one reading of it).
func ground_kind() -> StringName:
	var zzt := Time.get_ticks_usec()
	var vm := host.get_node_or_null(ValleyMounts.NODE_NAME) as ValleyMounts
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ground_kind:266")
	return vm.ground_kind(_actor().global_position) if vm != null else &"turf"


func _strip(enc: ValleyCombatEncounters, f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var got := SkFoeActs.disarm(enc, f)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _strip:271")
	if not bool(got["ok"]):
		return false
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _strip:273")
	last = {}
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _strip:274")
	if not bool(got["yielded"]):
		var it := _his_weapon(got)
		var g := PlayerGear.of(host.get(&"session"), _slot())
		if it != null and g != null:
			var r := g.take_new(it)
			if bool(r.get("ok", false)) and not bool(r.get("in_hand", false)):
				g.equip(int(r["item_id"]))             # (off with the knuckles: he has a better thing to hold)
			_sync_hands()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _strip:282")
	return _report(&"unarmed.strip", true, String(f["id"]))


## The bind: only the man whose blow he has just parried, and only while that opening lasts; it takes the opening's
## place (no riposte after it).
func _bind(enc: ValleyCombatEncounters) -> bool:
	var zzt := Time.get_ticks_usec()
	var feel: Variant = host.call(&"fight_feel", _slot()) if host.has_method(&"fight_feel") else null
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _bind:289")
	if not (feel is CombatFeelHooks) or not (feel as CombatFeelHooks).riposte_window_open():
		return false
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _bind:291")
	var f := SkFoeActs.rec(enc, (feel as CombatFeelHooks).riposte_on())
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _bind:292")
	if f.is_empty() or String(_pick(HAND_REACH_M + 0.5).get("id", "")) != String(f["id"]):
		return false
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _bind:294")
	var got := SkFoeActs.disarm(enc, f)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _bind:295")
	if not bool(got["ok"]):
		return _report(&"blade.bind", false, String(f["id"]), "nothing")
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _bind:297")
	(feel as CombatFeelHooks).spend_riposte()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _bind:298")
	if not bool(got["yielded"]):
		var it := _his_weapon(got)
		var gear: Variant = host.get(&"valley_gear")
		var g := PlayerGear.of(host.get(&"session"), _slot())
		if it != null and g != null and gear is ValleyGear:
			var r := g.take_new(it, false)
			if bool(r.get("ok", false)):
				(gear as ValleyGear).drop(int(r["item_id"]))
			_sync_hands()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _bind:307")
	return _report(&"blade.bind", true, String(f["id"]))


## The very weapon he fought with, as his body would have left it.
func _his_weapon(got: Dictionary) -> ItemModel:
	var zzt := Time.get_ticks_usec()
	var s := host.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _his_weapon:313")
	if s == null or String(got.get("base", "")) == "" or s.m9_world == null:
		return null
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _his_weapon:315")
	var plan := [{"base": String(got["base"]), "opts": {"tier": String(got["tier"]), "worn": 0.3}, "salt": 0}]
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _his_weapon:316")
	var made := ItemSources.make_all(plan, s.m9_world.item_ledger.data, GearMaker.context(s, int(got["foe_no"]), "poor"))
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _his_weapon:317")
	if made.is_empty():
		return null
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _his_weapon:319")
	made[0].owner_of_record = 0
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _his_weapon:320")
	return made[0]


func _sync_hands() -> void:
	var zzt := Time.get_ticks_usec()
	var gear: Variant = host.get(&"valley_gear")
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _sync_hands:325")
	if gear is ValleyGear:
		(gear as ValleyGear).sync(true, true)


# ------------------------------------------------------------------ the set point (polearm, the guard key)

func _hold_point(a: RigActor, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var set_it := a.fsm != null and a.fsm.state == ActionFSM.State.BLOCK and a.saddle == null and a.is_on_floor() \
		and Vector2(a.velocity.x, a.velocity.z).length() <= POINT_STILL_MPS
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _hold_point:334")
	_point_t = _point_t + dt if set_it else 0.0
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _hold_point:335")
	if _point_t < POINT_SET_S:
		_dist.clear()
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _hold_point:338")
	if SkWeaponFx.family_in_hand(host, _slot()) != "polearm" or not knows("polearm.act_set_point"):
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _hold_point:340")
	var enc := _enc()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _hold_point:341")
	if enc == null:
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _hold_point:343")
	var face := Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _hold_point:344")
	for row_v: Variant in enc.get_lock_on_candidates(_slot(), true):
		var row: Dictionary = row_v
		var id := String(row["id"])
		var to := (row["feet"] as Vector3) - a.global_position
		to.y = 0.0
		var d := to.length() - float(row.get("radius", 0.45))
		var was := float(_dist.get(id, d))
		_dist[id] = d
		# He came onto it on his own feet: outside the point a moment ago, inside it now, and before it.
		if was > POINT_M and d <= POINT_M and to.normalized().dot(face) >= POINT_COS:
			_run_onto(enc, a, id, to.normalized())


func _run_onto(enc: ValleyCombatEncounters, a: RigActor, id: String, dir: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var f := SkFoeActs.rec(enc, id)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:359")
	if f.is_empty() or (String(f["kind"]) != "wolf" and not SkFoeActs.man(f)) or a.vitals.stamina < POINT_STAMINA:
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:361")
	if not SkFoeActs._ready_again(enc, f, "point", SkFoeActs.BRACE_AGAIN_S):
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:363")
	a.vitals.spend(POINT_STAMINA)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:364")
	var lo: WeaponLoadoutController = host.call(&"fight_loadout", _slot())
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:365")
	var mv: Dictionary = lo.get_active_moveset().duplicate(true)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:366")
	mv.merge({"dmg_mult": POINT_HARM, "target_id": id, "reach_total_m": POINT_M + 0.4, "arc_deg": 120.0, "poise_damage": 1.0}, true)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:367")
	var res := enc.apply_player_melee_hit(a.global_position + Vector3(0.0, 1.1, 0.0), dir, mv, a.global_position, _slot())
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:368")
	if not bool(res.get("hit", false)):
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:370")
	if not bool(res.get("blocked", false)) and not bool(res.get("defeated", false)) and SkFoeActs.rec(enc, id).get("state", "") != "yielded":
		enc._stagger_target(f, SkFoeActs.BRACE_REEL_S)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:372")
	_report(&"polearm.set_point", true, id)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _run_onto:373")
	last["damage"] = float(res.get("damage", 0.0))


# ------------------------------------------------------------------ the pinning arrow (LivingValley.action_fire_recurve_bow)

## Marks an arrow loosed at `draw` as one that pins, and takes its price. True when it will.
func nock_pin(proj: RangedArrowProjectile, draw: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd nock_pin:381")
	if a == null or proj == null or draw < PIN_DRAW or not a.crouched or not knows("ranged.act_pin") or a.vitals.stamina < PIN_STAMINA:
		return false
	zzt = LoadTrace.zz(zzt, "sk_acts.gd nock_pin:383")
	a.vitals.spend(PIN_STAMINA)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd nock_pin:384")
	proj.impacted.connect(_on_pin_arrow)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd nock_pin:385")
	return true


func _on_pin_arrow(hit: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var enc := host.get(&"combat_encounters") as ValleyCombatEncounters
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _on_pin_arrow:390")
	if enc == null or not is_instance_valid(enc):
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _on_pin_arrow:392")
	var f := SkFoeActs.struck_by(enc, hit)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _on_pin_arrow:393")
	if f.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _on_pin_arrow:395")
	var shield := bool(f.get("blocking", false))
	zzt = LoadTrace.zz(zzt, "sk_acts.gd _on_pin_arrow:396")
	if SkFoeActs.pin(enc, f):
		_report(&"ranged.pin", true, String(f["id"]))
	elif shield:
		_report(&"ranged.pin", false, String(f["id"]), "shield")


# ------------------------------------------------------------------ in the saddle (ValleyMounts._on_rider_executed)

## The shove key on her back: she goes shoulder first into the man before her. False (and the old refusal stands) when
## the rider has not learnt it. A levelled spear turns her; a man already reeling cannot level one.
func ride_down(hb: HorseBody) -> bool:
	var zzt := Time.get_ticks_usec()
	if hb == null or not knows("riding.act_ride_down"):
		return false
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:409")
	var enc := _enc()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:410")
	if hb.speed < RIDE_MIN_MPS:
		_report(&"riding.down", false, "", "slow")
		return true
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:413")
	if hb.blown or hb.stamina < RIDE_STAMINA or _clock - _ride_at < RIDE_AGAIN_S:
		_report(&"riding.down", false, "", "blown")
		return true
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:416")
	var best := {}
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:417")
	var best_d := RIDE_REACH_M
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:418")
	for row_v: Variant in (enc.get_lock_on_candidates(_slot(), true) if enc != null else []):
		var row: Dictionary = row_v
		var f := SkFoeActs.rec(enc, String(row["id"]))
		var to := (row["feet"] as Vector3) - hb.global_position
		to.y = 0.0
		if (SkFoeActs.man(f) or String(f.get("kind", "")) == "wolf") and to.length() < best_d and to.normalized().dot(hb.forward()) > 0.6:
			best = f
			best_d = to.length()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:426")
	if best.is_empty():
		_report(&"riding.down", false, "", "nobody")
		return true
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:429")
	_ride_at = _clock
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:430")
	hb.stamina = maxf(0.0, hb.stamina - RIDE_STAMINA)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:431")
	var id := String(best["id"])
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:432")
	if POLEARMS.has(String(best.get("archetype", ""))) and not bool(best.get("disarmed", false)) and not SkFoeActs.reeling(best) and not SkFoeActs.blind(best):
		hb.speed *= 0.2
		_report(&"riding.down", false, id, "spear")
		return true
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:436")
	hb.speed *= 0.5
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:437")
	var dir := hb.forward()
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:438")
	enc._apply_damage_to_target(best, {"raw_damage": RIDE_HARM, "armor_pierce": 0.2, "poise_damage": 30.0, "guard_break": true,
		"hit_dir": dir, "heavy": true, "source": "sk_act", "attacker_slot": _slot(), "attacker_pos": hb.global_position})
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:440")
	if bool(best.get("alive", false)) and String(best.get("state", "")) != "yielded":
		enc._stagger_target(best, RIDE_REEL_S)
		enc.nudge_target(id, dir * RIDE_BACK_M)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:443")
	_report(&"riding.down", true, id)
	zzt = LoadTrace.zz(zzt, "sk_acts.gd ride_down:444")
	return true
