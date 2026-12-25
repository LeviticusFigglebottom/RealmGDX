class_name ValleyLaw
extends RefCounted
## B2 cloud X, part 5 (law; docs/cloud/x/law.md): the law the player lives under in the walked valley. The rules are
## the existing models' (CcSession: TrialSim bounties and trials, DisguiseSim disguises, UnderworldSim fence, goods
## and contracts; Belorgard's PersonStore: witnesses, warrants, the watch); this object joins them to the one purse,
## the pack and the clock, and keeps the little the models do not: a sentence being served, the goods held while
## it is, which bounty answers which crime, the fence's job in hand. ValleyLawLife puts it on the interact key.
##
## Regulated and bounded (docs/VISION.md 2.1):
##   - the mean is "nobody is wanted": every open crime's bounty wears off by BOUNTY_DECAY_CP a day; at 0 the crime
##     is let go and the watch's warrant for it closes, so the guard goes back to his rounds;
##   - one crime's bounty is the watch's own fine (DialogueService.arrest_fine) clamped to FINE_MIN_CP..FINE_MAX_CP,
##     and a slot's petty crimes never pass BOUNTY_CAP_CP (economy.price_band's default 4 x the base fine of 30); a
##     fire set costs more (GRANARY_MIN_CP..GRANARY_MAX_CP, on top); a court fine is paid from the purse and never
##     more than the two together;
##   - a sentence is SENTENCE_MIN_H..SENTENCE_MAX_H hours of the game clock, scaled by the crime's fine;
##   - the fence's syndicate heat rises with every sale and job (UnderworldSim) and falls back HEAT_DECAY a day to
##     where it started; at the model's lockdown cap the fence will not deal;
##   - a disguise hides the wearer from a witness or a guard farther than IDENTIFY_M (a fixed rule, no roll); closer,
##     it is seen through. Each crime done in it wears it by DISGUISE_WEAR (DisguiseSim integrity); below
##     DISGUISE_TORN it hides nobody and is thrown away, so one disguise covers two crimes.
## GameSession subsystem "valley_law" (PLYR, per slot). Per player slot; no singletons, no RNG.

const SUB_NAME := "valley_law"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Judge := preload("res://people/deed_judge.gd")
const E := preload("res://people/people_enums.gd")

## A witness this close to the act sees the face under a hood (the guard too, on his rounds).
const IDENTIFY_M := 2.5
## Cloud SK (roguery): unhooded, the farthest a witness can be and still put a name to the thief, before perks (the
## witnesses' own sight range, CrimeWitness realistic 18 m: with no perk everyone who saw can name).
const NAME_M := 18.0
## The hue and cry: a named crime's first witness calls the nearest guard within this distance.
const HUE_M := 40.0
const FINE_MIN_CP := 10
const FINE_MAX_CP := 40
## economy.price_band (default 4) x the base theft fine (30 coppers): no slot is wanted for more than this.
const BOUNTY_CAP_CP := 120
const BOUNTY_DECAY_CP := 6
## A burnt granary (QA audit 2 #4: 20 coppers for a famine): the town asks what its bread now costs, the measures that
## would lift the shortage at the market's price (ValleyDeedConsequences.shortage), never less than GRANARY_MIN_CP and
## never more than GRANARY_MAX_CP. Any other building set alight is ARSON_CP. These stand above BOUNTY_CAP_CP, which
## holds the petty crimes only; a slot's whole bounty never passes BOUNTY_CAP_CP + GRANARY_MAX_CP.
const GRANARY_MIN_CP := 160
const GRANARY_MAX_CP := 300
const ARSON_CP := 80
## A fire lights the face of whoever set it while it catches: from BLAZE_GRACE_S to BLAZE_S real seconds after, anyone
## awake and out of doors with a clear line who sees you within BLAZE_LIT_M of it, from no farther than BLAZE_SEEN_M,
## saw you at it and can name you. After that a crowd has gathered (the town comes to a fire) and who stands there
## proves nothing: those who only came to the fire know that it burnt, not by whose hand. Nobody saw: nobody is charged.
const BLAZE_S := 20.0
const BLAZE_GRACE_S := 3.0
const BLAZE_LIT_M := 25.0
const BLAZE_SEEN_M := 40.0
## Crimes already answered in full (gaol, going quietly), the newest kept: a late report does not charge them again.
const ANSWERED_KEEP := 64
const SENTENCE_MIN_H := 4
const SENTENCE_MAX_H := 48
const STOCKS_H := 2
const SYNDICATE := "thieves_guild"
const HEAT_DECAY := 0.03
## Where each syndicate's heat settles back to (UnderworldSim's starting heat).
const HEAT_FLOOR := {"thieves_guild": 0.20, "smugglers_ring": 0.15}
const DISGUISE_PRICE_CP := 150
const DISGUISE_WEAR := 0.25
const DISGUISE_TORN := 0.45      # DisguiseSim's own "torn disguise" line
const GOODS_VALUE_CP := 30
## Lifted wares are goods in the one inventory (cloud W ledger): ItemLedger stacks of GOODS_ID, `stolen` marked, src
## GOODS_SRC. They are alike (one kind, one value, no name or wear of their own), so a stack, not an item each.
const GOODS_ID := "stall_wares"
const GOODS_SRC := "x_law"
const GOODS_NAME := "wares"
const GOODS_NOTORIETY := 0.35    # UnderworldSim.register_item's own default for stolen goods
const JOB_REWARD_MIN_CP := 20
const JOB_REWARD_MAX_CP := 40
const JURISDICTION := "crown_watch"
## The fantasy money word for a const context; text says a sum through VoiceWords.money(n) (docs/cloud/x/VOICE.md).
const COIN_WORD := "coppers"
## Resisting the watch (AUDIT_1 item 9): an Assault deed on the guard with this subkind, and the guard's blow.
const RESIST_SUBKIND := "resist_arrest"
const RESIST_BLOW_HP := 15
const BREAK_SUBKIND := "lockup_break"      # lane DG ways: out of the lock-up by a hole under its bars
## Cloud SK magic: the crime of a prisoner who got out (a Vandalism deed: the bars).
const ESCAPE_SUBKIND := "escape.lockup"

var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null
var _session_ref: WeakRef = null
var _slots: Dictionary = {}      # slot -> state (see _st)
## The law in the country's towns (ValleyLawTowns, set by ValleyLawLife; null with no walked world): where the player
## stands, who keeps the watch and who sits in court there.
var towns: ValleyLawTowns = null
var _blaze: Dictionary = {}      # slot -> {ev, pos, left, until} an unseen fire just catching (not saved: seconds)
var _known_sig: Dictionary = {}  # slot -> what charge_known last looked at (skips an unchanged town)
var _hue: Dictionary = {}        # slot -> [{guard, ev, teller}] cries not yet carried to the watch (not saved: seconds)


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> ValleyLaw:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd register:108")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_law.gd register:110")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_law.gd register:111")
	if cur is ValleyLaw:
		(cur as ValleyLaw).session = p_session
		(cur as ValleyLaw).bind_surfaces()
		return cur as ValleyLaw
	zzt = LoadTrace.zz(zzt, "valley_law.gd register:115")
	var v := ValleyLaw.new()
	zzt = LoadTrace.zz(zzt, "valley_law.gd register:116")
	v.session = p_session
	zzt = LoadTrace.zz(zzt, "valley_law.gd register:117")
	gs.register_subsystem(SUB_NAME, v)
	zzt = LoadTrace.zz(zzt, "valley_law.gd register:118")
	v.bind_surfaces()
	zzt = LoadTrace.zz(zzt, "valley_law.gd register:119")
	return v


static func of(p_session: Object) -> ValleyLaw:
	var zzt := Time.get_ticks_usec()
	if p_session == null or not is_instance_valid(p_session) or not (&"game_session" in p_session):
		return null
	zzt = LoadTrace.zz(zzt, "valley_law.gd of:125")
	var gs: GameSession = p_session.get(&"game_session") as GameSession
	zzt = LoadTrace.zz(zzt, "valley_law.gd of:126")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_law.gd of:128")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_law.gd of:129")
	if cur is ValleyLaw:
		(cur as ValleyLaw).bind_surfaces()
		return cur as ValleyLaw
	zzt = LoadTrace.zz(zzt, "valley_law.gd of:132")
	return register(p_session)


## The session's ValleySurfaces read the one wanted record from here, and mirror their fines into it (AUDIT_1 item 9).
func bind_surfaces() -> void:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd bind_surfaces:138")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd bind_surfaces:139")
	if surf is ValleySurfaces and (surf as ValleySurfaces).law_record.get_object() != self:
		(surf as ValleySurfaces).law_record = record
		(surf as ValleySurfaces).law_fine = on_fine


func _st(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = {"sentence": {}, "disguise_owned": false, "crimes": {}, "goods_seq": 0,
			"job": {}, "last_job_day": -1, "decay_day": -1, "served_h": 0, "unnamed": 0, "trials": 0, "answered": [], "owed": {}}
	zzt = LoadTrace.zz(zzt, "valley_law.gd _st:148")
	return _slots[slot]


func slot_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _st(slot).duplicate(true)


## Cloud X stealth: the slot's light fingers, live (ValleyThiefLife keeps it): {lifted: person id -> day of the last try,
## box_n: which lock the stall's chest wears, box_open, box_empty, box_day: the day it was opened (-1: locked), box_seen:
## the lock he was seen at, missing: thefts whose
## owner has not noticed yet [{ev, who, at, what}], eye_told}.
func thief(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd thief:161")
	if not st.has("thief"):
		st["thief"] = {"lifted": {}, "box_n": 0, "box_open": false, "box_empty": false, "box_day": -1, "box_seen": -1, "missing": [], "eye_told": false}
	zzt = LoadTrace.zz(zzt, "valley_law.gd thief:163")
	return st["thief"]


static func _load_thief(v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (v is Dictionary):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_thief:169")
	var d: Dictionary = v
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_thief:170")
	var lifted := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_thief:171")
	var lv: Variant = d.get("lifted", {})
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_thief:172")
	for k: Variant in ((lv as Dictionary) if lv is Dictionary else {}):
		lifted[String(k)] = int((lv as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_thief:174")
	var missing: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_thief:175")
	var mv: Variant = d.get("missing", [])
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_thief:176")
	for m: Variant in ((mv as Array) if mv is Array else []):
		if m is Dictionary:
			missing.append({"ev": int((m as Dictionary).get("ev", 0)), "who": int((m as Dictionary).get("who", 0)),
				"at": int((m as Dictionary).get("at", 0)), "what": String((m as Dictionary).get("what", ""))})
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_thief:180")
	return {"lifted": lifted, "box_n": int(d.get("box_n", 0)), "box_open": bool(d.get("box_open", false)), "box_empty": bool(d.get("box_empty", false)), "box_day": int(d.get("box_day", -1)),
		"box_seen": int(d.get("box_seen", -1)), "missing": missing, "eye_told": bool(d.get("eye_told", false))}


# ------------------------------------------------------------------ the models

func cc(slot: int) -> CcSession:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd cc:188")
	if s == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_law.gd cc:190")
	var c: Variant = s.get(&"hub_cc")
	zzt = LoadTrace.zz(zzt, "valley_law.gd cc:191")
	if (c == null or not (c as CcSession).is_slot_active(slot)) and s.has_method(&"ensure_hub_models"):
		s.call(&"ensure_hub_models", slot)
		c = s.get(&"hub_cc")
	zzt = LoadTrace.zz(zzt, "valley_law.gd cc:194")
	if c is CcSession:
		_adopt_old_goods(slot, c as CcSession)
	zzt = LoadTrace.zz(zzt, "valley_law.gd cc:196")
	return c as CcSession


## The one inventory (session.m9_world.item_ledger) when the slot is in it, else null.
func ledger(slot: int) -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd ledger:202")
	var m9: Variant = s.get(&"m9_world") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd ledger:203")
	var led: ItemLedger = (m9 as M9WorldState).item_ledger if m9 is M9WorldState else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd ledger:204")
	return led if led != null and led.is_slot_active(slot) else null


## Binds the Crime page's underworld to the one inventory, and moves anything still in the old place (a save from
## before cloud W: UnderworldSim items_by_slot; a fence's laundered good collected through the command lane) into
## the ledger once, as GOODS_ID stacks with their stolen mark. The old place is emptied. Returns the count moved.
func _adopt_old_goods(slot: int, c: CcSession) -> int:
	var zzt := Time.get_ticks_usec()
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:212")
	if led == null or c.underworld == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:214")
	if c.underworld.item_ledger != led:
		c.underworld.item_ledger = led
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:216")
	var items: Dictionary = c.underworld.items_by_slot.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:217")
	if items.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:219")
	var ids: Array = items.keys()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:220")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:221")
	var moved := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:222")
	for iid: Variant in ids:
		var it: Variant = items[iid]
		if it is Dictionary:
			moved += led.add_goods(slot, GOODS_ID, 1, {"stolen": bool((it as Dictionary).get("stolen", false)), "src": GOODS_SRC})
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:226")
	items.clear()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _adopt_old_goods:227")
	return moved


func deeds() -> Object:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd deeds:232")
	return s.get(&"deeds") if s != null else null


func store() -> Object:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd store:237")
	return d.call(&"ensure") if d != null else null


func now_tick() -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd now_tick:242")
	if s == null or s.get(&"chronicle") == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd now_tick:244")
	return int(s.chronicle.call(&"get_tick"))


func today() -> int:
	var zzt := Time.get_ticks_usec()
	return now_tick() / TICKS_PER_DAY


func purse(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd purse:253")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd purse:254")
	if not (surf is ValleySurfaces) or not (surf as ValleySurfaces).has_player(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd purse:256")
	return (surf as ValleySurfaces).coin_of(slot)


## Moves `cp` (negative: takes) through the one purse and its mirrors (ValleyRankVerbs._pay). Returns the purse.
func pay(slot: int, cp: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay:262")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay:263")
	if not (surf is ValleySurfaces) or not (surf as ValleySurfaces).has_player(slot):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay:265")
	var pv: Variant = s.get(&"purse")
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay:266")
	if pv is ValleyPurse:
		(pv as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay:268")
	(surf as ValleySurfaces).credit_coin(slot, cp)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay:269")
	if pv is ValleyPurse:
		(pv as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay:271")
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay:272")
	if d != null and d.has_method(&"reconcile_purse"):
		d.call(&"reconcile_purse", slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay:274")
	return (surf as ValleySurfaces).coin_of(slot)


func _journal(slot: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd _journal:279")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd _journal:280")
	if surf is ValleySurfaces and (surf as ValleySurfaces).has_player(slot):
		(surf as ValleySurfaces).submit(slot, &"add_journal", {kind = &"deed", title = title, body = body})
		(surf as ValleySurfaces).flush()


## Runs an UnderworldSim op against the one purse: the model's coin is set to the purse first, and what the op moved
## (a fence's payout, a fee, a reward) is carried into the purse after.
func _uw_call(slot: int, op: Callable) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _uw_call:289")
	if c == null:
		return {"ok": false, "error": "no_crime_models"}
	zzt = LoadTrace.zz(zzt, "valley_law.gd _uw_call:291")
	reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _uw_call:292")
	var r: Dictionary = op.call(c.underworld)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _uw_call:293")
	reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _uw_call:294")
	return r


## ValleyPurse mirrors the crime models' coin (TrialSim and UnderworldSim coin_by_slot): before an op the mirrors
## hold the purse, after it what the op moved is carried into the purse (and every other mirror) once.
func reconcile(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd reconcile:301")
	var pv: Variant = s.get(&"purse") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd reconcile:302")
	if pv is ValleyPurse:
		(pv as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd reconcile:304")
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd reconcile:305")
	if d != null and d.has_method(&"reconcile_purse"):
		d.call(&"reconcile_purse", slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd reconcile:307")
	return purse(slot)


# ------------------------------------------------------------------ witnesses and the disguise

## Cloud SK: a perk key's value for `slot` (SkillBook.fx), `ident` when the session has no book.
func _fx(slot: int, key: String, ident: float, scope := "self") -> float:
	var zzt := Time.get_ticks_usec()
	var b := SkillBook.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd _fx:315")
	return b.fx(slot, key, scope) if b != null else ident


func disguised(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd disguised:320")
	if c == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd disguised:322")
	var d: Dictionary = c.disguise.get_disguise(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd disguised:323")
	return bool(d.get("active", false)) and not bool(d.get("blown", false)) and float(d.get("integrity", 0.0)) >= DISGUISE_TORN


## Who can name the agent of a `kind` deed done at `pos` before witnesses `wit`: everyone, unless the player wears a
## disguise; then only a witness within IDENTIFY_M (CrimeWitness.identifying), and that one sees through it.
func identify(slot: int, kind: StringName, pos: Vector3, observers: Array, wit: Array, sub: StringName = &"") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not Judge.is_crime(kind, sub):
		return {"identified": true, "by": wit.duplicate(), "disguised": false}
	zzt = LoadTrace.zz(zzt, "valley_law.gd identify:331")
	if not disguised(slot):
		# cloud SK: roguery.name_range_mult: unhooded, only a witness within NAME_M x this can name the thief.
		var nr := _fx(slot, "roguery.name_range_mult", 1.0)
		if nr >= 0.999 or wit.is_empty():
			return {"identified": true, "by": wit.duplicate(), "disguised": false}
		var by0 := CrimeWitness.identifying(observers, pos, wit, NAME_M * nr)
		return {"identified": not by0.is_empty(), "by": by0, "disguised": false, "name_m": NAME_M * nr}
	# cloud SK: roguery.hood_m_mult (how close to see through the hood), roguery.hood_wear_mult (wear a crime)
	zzt = LoadTrace.zz(zzt, "valley_law.gd identify:339")
	var by := CrimeWitness.identifying(observers, pos, wit, hood_m(slot))
	zzt = LoadTrace.zz(zzt, "valley_law.gd identify:340")
	var seen_through := not by.is_empty()
	zzt = LoadTrace.zz(zzt, "valley_law.gd identify:341")
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd identify:342")
	if seen_through:
		c.disguise.mark_blown(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd identify:344")
	var dmg: Dictionary = c.disguise.damage_disguise(slot, hood_wear(slot))
	zzt = LoadTrace.zz(zzt, "valley_law.gd identify:345")
	var torn := float(dmg.get("integrity", 1.0)) < DISGUISE_TORN
	zzt = LoadTrace.zz(zzt, "valley_law.gd identify:346")
	if torn or seen_through:
		_st(slot)["disguise_owned"] = false      # a blown or worn-out disguise is thrown away
	zzt = LoadTrace.zz(zzt, "valley_law.gd identify:348")
	return {"identified": seen_through, "by": by, "disguised": true, "seen_through": seen_through, "torn": torn}


## Whether anyone of the witnesses `wit` could put a name to `slot` for an act at `pos`: `identify`'s own rule, asked
## beforehand (it wears no disguise and charges nobody). For the awareness eye.
func would_name(slot: int, pos: Vector3, observers: Array, wit: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	var hooded := disguised(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd would_name:355")
	var nr := _fx(slot, "roguery.name_range_mult", 1.0)
	zzt = LoadTrace.zz(zzt, "valley_law.gd would_name:356")
	if not hooded and nr >= 0.999:
		return not wit.is_empty()
	zzt = LoadTrace.zz(zzt, "valley_law.gd would_name:358")
	return not CrimeWitness.identifying(observers, pos, wit, hood_m(slot) if hooded else NAME_M * nr).is_empty()


## Cloud SK: how close (m) a witness or a guard must come to see through `slot`'s hood (IDENTIFY_M x roguery.hood_m_mult).
func hood_m(slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	return IDENTIFY_M * _fx(slot, "roguery.hood_m_mult", 1.0)


## Cloud SK: how much one crime wears `slot`'s disguise (DISGUISE_WEAR x roguery.hood_wear_mult).
func hood_wear(slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	return DISGUISE_WEAR * _fx(slot, "roguery.hood_wear_mult", 1.0)


## Cloud SK: the bounty a named crime with the watch's fine `fine` posts (clamped, x roguery.bounty_mult, at least 1).
func bounty_for(slot: int, fine: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, roundi(float(fine) * _fx(slot, "roguery.bounty_mult", 1.0)))


## Cloud SK: what the fence pays for goods his cut values at `raw` (x roguery.fence_pay_mult).
func fence_pay(slot: int, raw: int) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(float(raw) * _fx(slot, "roguery.fence_pay_mult", 1.0))


## Cloud SK: the syndicate job's pay at standing rank `rank` (bounded, + roguery.job_reward_add).
func job_reward(slot: int, rank: int) -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(JOB_REWARD_MIN_CP + 5 * rank, JOB_REWARD_MIN_CP, JOB_REWARD_MAX_CP) + roundi(_fx(slot, "roguery.job_reward_add", 0.0))


## A deed recorded by ValleyDeeds.record: a named, witnessed crime posts its bounty (TrialSim) and the first witness
## raises the hue and cry to the nearest guard (who takes the warrant on the watch's next hour). An unnamed one is
## only counted.
func on_deed(slot: int, rec: Dictionary, observers: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var kind := StringName(String(rec.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_deed:391")
	if not Judge.is_crime(kind, StringName(String(rec.get("subkind", "")))):
		return
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_deed:393")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_deed:394")
	if not bool(rec.get("identified", true)):
		st["unnamed"] = int(st["unnamed"]) + 1
		return
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_deed:397")
	var ev := int(rec.get("event", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_deed:398")
	var wit: Array = rec.get("witnesses", [])
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_deed:399")
	if ev == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_deed:401")
	if wit.is_empty() and bool(rec.get("cries", false)) and int(rec.get("victim", 0)) != 0:
		wit = [int(rec["victim"])]           # caught with a hand in the drawer: the keeper is witness enough
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_deed:403")
	if wit.is_empty():
		if kind == &"Arson":
			_blaze[slot] = {"ev": ev, "pos": rec.get("pos", Vector3.ZERO), "left": BLAZE_S, "until": now_tick() + 60}
		return
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_deed:407")
	_charge_seen(slot, ev, rec, observers, wit)


## Crime `ev` was seen by `wit`: the bounty is posted now and the hue and cry goes to the nearest guard. A fire is
## seen by the whole watch: with no guard within HUE_M the farthest one out of doors hears of it, and with none
## out of doors the bell gets the watch captain up.
func _charge_seen(slot: int, ev: int, rec: Dictionary, observers: Array, wit: Array) -> void:
	var zzt := Time.get_ticks_usec()
	post_bounty(slot, ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _charge_seen:415")
	var fire := String(rec.get("kind", "")) == "Arson"
	zzt = LoadTrace.zz(zzt, "valley_law.gd _charge_seen:416")
	var guard := _nearest_guard(observers, rec.get("pos", Vector3.ZERO) as Vector3, int(rec.get("agent", 0)), INF if fire else HUE_M)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _charge_seen:417")
	if guard == "" and fire:
		guard = captain_key(ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _charge_seen:419")
	if guard != "":
		# The cry is carried to the guard by the walked town (ValleyLawLife's frame calls raise_hue): a headless
		# session without bodies keeps the old chain (the nightly report).
		if not _hue.has(slot):
			_hue[slot] = []
		(_hue[slot] as Array).append({"guard": guard, "ev": ev, "teller": int(wit[0])})
		rec["hue_and_cry"] = guard


## Whether an unseen fire of the slot's is still catching (its light can still name them).
func blaze_burning(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _blaze.has(slot)


## One look round an unseen fire (ValleyLawLife, twice a second): whoever now sees the slot by its light names them,
## and it is charged there and then. Returns the witnesses (Person ids), [] when nobody did.
func watch_blaze(slot: int, dt: float, player_pos: Vector3, observers: Array, los: Callable) -> Array:
	var zzt := Time.get_ticks_usec()
	if not _blaze.has(slot):
		return []
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:438")
	var b: Dictionary = _blaze[slot]
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:439")
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:440")
	var ev := int(b.ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:441")
	if s == null or not s.events.has(ev) or float(b.left) <= 0.0 or now_tick() > int(b.until) or is_answered(slot, ev):
		_blaze.erase(slot)
		return []
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:444")
	b["left"] = float(b.left) - dt
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:445")
	if float(b.left) > BLAZE_S - BLAZE_GRACE_S or player_pos == Vector3.INF or disguised(slot):
		return []
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:447")
	var at: Vector3 = b.pos
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:448")
	if Vector2(player_pos.x - at.x, player_pos.z - at.z).length() > BLAZE_LIT_M:
		return []
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:450")
	var pid := int(deeds().call(&"person_of", slot))
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:451")
	var chest := player_pos + Vector3(0.0, 1.2, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:452")
	var saw: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:453")
	for o: Dictionary in observers:
		var id := int(o.get("id", 0))
		var p: Vector3 = o.get("pos", Vector3.INF)
		if id == 0 or id == pid or not bool(o.get("awake", true)) or p.distance_to(chest) > BLAZE_SEEN_M * float(o.get("sight", 1.0)):
			continue
		if los.is_valid() and not bool(los.call(p, player_pos)):
			continue
		saw.append(id)
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:461")
	if saw.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:463")
	saw.sort()
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:464")
	saw = ValleyDeeds.enter_guests(observers, saw, true)
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:465")
	_blaze.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:466")
	for id: int in saw:
		s.add_info(id, ev, 0, 230, 0, 0, 230)
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:468")
	var e: Dictionary = s.events[ev]
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:469")
	e.flags = (int(e.flags) & ~E.E_SECRET) | E.E_WITNESSED
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:470")
	s._touch("events", ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:471")
	for rec: Dictionary in (deeds().get(&"log") as Array):
		if int(rec.get("event", 0)) == ev:
			rec["witnesses"] = saw.duplicate()
			rec["identified_by"] = saw.duplicate()
			break
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:476")
	_charge_seen(slot, ev, {"kind": "Arson", "pos": at, "agent": pid}, observers, saw)  # l10n: ok (a deed's kind in the rules)
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_blaze:477")
	return saw


# ------------------------------------------------------------------ which town's (docs/cloud/x/roles.md)

## So long after a crime the other towns of the same realm have word of it, and their watch asks for it too.
const WORD_TICKS := 1440


## The country town the local player stands in: its settlement id, 0 for the home valley and the open country.
func here_sid() -> int:
	var zzt := Time.get_ticks_usec()
	return int(towns.here().sid) if towns != null else 0


## The name of the town whose law answers here.
func here_name() -> String:
	var zzt := Time.get_ticks_usec()
	if here_sid() != 0:
		return String(towns.here().name)
	zzt = LoadTrace.zz(zzt, "valley_law.gd here_name:495")
	return String(session.call(&"settlement_name")) if session != null and session.has_method(&"settlement_name") else ""


## The store's place of the country town he stands in (0: the home valley's own places). A deed done now lies there.
func place_here() -> int:
	var zzt := Time.get_ticks_usec()
	return towns.place_of(store(), towns.town(here_sid())) if here_sid() != 0 else 0


## The town crime `ev` was done in: {sid, name}; sid 0 for the home valley's (and for every deed of an older save).
func town_of(ev: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd town_of:506")
	var e: Dictionary = s.events.get(ev, {}) if s != null else {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd town_of:507")
	var pl: Dictionary = s.places.get(int(e.get("place", 0)), {}) if s != null else {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd town_of:508")
	var key := String(pl.get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_law.gd town_of:509")
	if key.begins_with(ValleyLawTowns.PLACE_KEY):
		return {"sid": key.trim_prefix(ValleyLawTowns.PLACE_KEY).to_int(), "name": String(pl.name)}
	zzt = LoadTrace.zz(zzt, "valley_law.gd town_of:511")
	return {"sid": 0, "name": String((s.places.get(int(s.settlement_id), {}) as Dictionary).get("name", "")) if s != null else ""}


var _realms: Dictionary = {}         # settlement id -> the realm that holds it, as of `_realms_h`
var _realms_h := -1


## The realm that holds town `sid` today (0 for the home valley's town; the answer 0: nobody's).
func realm_of(sid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var h := now_tick() / 60
	zzt = LoadTrace.zz(zzt, "valley_law.gd realm_of:521")
	if h != _realms_h and session != null and session.get(&"chronicle") != null:
		_realms_h = h
		_realms.clear()
		for row: Variant in session.chronicle.call(&"get_settlements"):
			if row is Dictionary:
				_realms[int((row as Dictionary).get("id", 0))] = int((row as Dictionary).get("owner", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd realm_of:527")
	return int(_realms.get(sid if sid != 0 else home_sid(), 0))


## The Chronicle's id of the home valley's own town.
func home_sid() -> int:
	var zzt := Time.get_ticks_usec()
	var h := ValleyHomes.of(session)
	zzt = LoadTrace.zz(zzt, "valley_law.gd home_sid:533")
	return h.hub_settlement_id() if h != null else 0


## Does the watch of where he stands ask for crime `ev`? Its own town always; another of the same realm once word is there.
func asked_here(ev: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var at := int(town_of(ev).sid)
	zzt = LoadTrace.zz(zzt, "valley_law.gd asked_here:539")
	var here := here_sid()
	zzt = LoadTrace.zz(zzt, "valley_law.gd asked_here:540")
	if at == here:
		return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd asked_here:542")
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd asked_here:543")
	var r := realm_of(here)
	zzt = LoadTrace.zz(zzt, "valley_law.gd asked_here:544")
	return s != null and s.events.has(ev) and r != 0 and r == realm_of(at) and now_tick() - int((s.events[ev] as Dictionary).tick) >= WORD_TICKS


## The part of the one sheet that is asked for where he stands.
func charges_here(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return open_charges(slot).filter(func(ch: Dictionary) -> bool: return int(ch.ev) == 0 or asked_here(int(ch.ev)))


## Who in the town of crime `ev` is told of it ("" when nobody of that town can be).
func captain_key(ev: int) -> String:
	var zzt := Time.get_ticks_usec()
	var sid := int(town_of(ev).sid)
	zzt = LoadTrace.zz(zzt, "valley_law.gd captain_key:555")
	if sid == 0:
		return ValleyDeeds.WATCH_CAPTAIN_KEY
	zzt = LoadTrace.zz(zzt, "valley_law.gd captain_key:557")
	return towns.watch_key(sid) if towns != null else ""


## Whether guard `g` keeps the watch where the player stands.
func is_local_guard(g: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd is_local_guard:563")
	if not s.persons.has(g):
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd is_local_guard:565")
	var place := place_here()
	zzt = LoadTrace.zz(zzt, "valley_law.gd is_local_guard:566")
	return int(s.persons[g].residence) == (place if place != 0 else int(s.settlement_id))


## The warrant goes where he goes: what is asked for here and is in the hands of another town's guard (or of nobody, and
## was done elsewhere) is taken up by this town's watch. One guard at a time; true when somebody took it.
func carry_warrant(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd carry_warrant:573")
	if s == null or towns == null or bool((deeds().call(&"arrest_goal", slot) as Dictionary).get("here", false)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd carry_warrant:575")
	for ch: Dictionary in open_charges(slot):
		var ev := int(ch.ev)
		if ev == 0 or not s.events.has(ev) or not asked_here(ev):
			continue
		var holder := PeopleSim._warrant_holder(s, ev)
		if holder == 0 and int(town_of(ev).sid) == here_sid():
			continue                             # its own town's hue and cry sees to it
		var key := ValleyDeeds.WATCH_CAPTAIN_KEY if here_sid() == 0 else towns.watch_key(here_sid())
		var g := int(s.person_by_key(StringName(key))) if key != "" else 0
		if g == 0 or not (s.goals.get(g, {}) as Dictionary).is_empty():
			return false
		if holder != 0:
			s.goals.erase(holder)
			s._touch("goals", holder)
		deeds().call(&"_tell", key, ev, _teller_of(ev))
		PeopleSim._apply_goal(s, {"issuer": g, "target": int(deeds().call(&"person_of", slot)), "event": ev})
		return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd carry_warrant:592")
	return false


## The hue and cry of named crimes reaches the guards called (once each), and each guard told takes the warrant at
## once if he has none in hand. Returns how many were told.
func raise_hue(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var q: Array = _hue.get(slot, [])
	zzt = LoadTrace.zz(zzt, "valley_law.gd raise_hue:599")
	if q.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd raise_hue:601")
	_hue.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd raise_hue:602")
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd raise_hue:603")
	for h: Dictionary in q:
		d.call(&"_tell", String(h.guard), int(h.ev), int(h.teller))
		var s: Object = store()
		var g := int(s.person_by_key(StringName(String(h.guard))))
		if g != 0:
			var c := PeopleSim._guard_intent(s, g)
			if not c.is_empty():
				PeopleSim._apply_goal(s, c)
	zzt = LoadTrace.zz(zzt, "valley_law.gd raise_hue:611")
	return q.size()


func _nearest_guard(observers: Array, at: Vector3, agent: int, within := HUE_M) -> String:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _nearest_guard:616")
	var best := ""
	zzt = LoadTrace.zz(zzt, "valley_law.gd _nearest_guard:617")
	var bd := within
	zzt = LoadTrace.zz(zzt, "valley_law.gd _nearest_guard:618")
	for o: Dictionary in observers:
		var id := int(o.get("id", 0))
		if id == agent or not s.persons.has(id) or s.token(int(s.persons[id].role)) != &"role.guard":
			continue
		if not is_local_guard(id):
			continue
		var p: Vector3 = o.get("pos", Vector3.INF)
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d <= bd:
			bd = d
			best = String(o.get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_law.gd _nearest_guard:629")
	return best


## The bounty for crime event `ev` (once): the watch's fine for it, clamped, within the slot's cap. Returns what was
## added (cp), or -1 when it already stands.
func post_bounty(slot: int, ev: int) -> int:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:636")
	if is_answered(slot, ev):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:638")
	for k: Variant in (st["crimes"] as Dictionary).keys():
		if int(st["crimes"][k]) == ev:
			return -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:641")
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:642")
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:643")
	if c == null or s == null or not s.events.has(ev):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:645")
	var e: Dictionary = s.events[ev]
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:646")
	var kname := "Theft"  # l10n: ok (a deed's kind in the rules)
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:647")
	var dk := int(e.get("deed_kind", -1))
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:648")
	if dk >= 0 and dk < E.DEED_KINDS.size():
		kname = String(E.DEED_KINDS[dk])
	# Each crime carries its own fine (and wears off on its own); the slot's total is held at the cap.
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:651")
	var add := bounty_for(slot, fine_for(ev))   # cloud SK: the fine as X counts it, then the perk
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:652")
	var wids: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:653")
	for id: int in s.persons.keys():
		if not s.is_player(id) and int(s.info_row(id, ev).get("hops", -1)) == 0 and not PeopleSim.keeps_quiet(s, id, ev):
			wids.append(id)
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:656")
	wids.sort()
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:657")
	var sub := int(e.get("subkind", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:658")
	var r: Dictionary = c.trials.record_crime(slot, {"deed_kind": kname, "subtype": String(s.token(sub)) if sub != 0 else "",
		"faction_id": JURISDICTION, "hops": 0, "confidence": 230, "bounty_delta": add, "witness_ids": wids.slice(0, 8),
		"tick": now_tick(), "traced": true})
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:661")
	if not bool(r.get("ok", false)):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:663")
	(st["crimes"] as Dictionary)[str(int((r["crime"] as Dictionary)["crime_id"]))] = ev
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:664")
	c.trials.bounty_by_slot[slot] = mini(int(c.trials.bounty_by_slot.get(slot, 0)), cap_of(slot))
	zzt = LoadTrace.zz(zzt, "valley_law.gd post_bounty:665")
	return add


## What the watch asks for crime event `ev` (see GRANARY_MIN_CP).
func fine_for(ev: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_for:671")
	var e: Dictionary = s.events.get(ev, {})
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_for:672")
	var usual := _usual_fine(ev)
	# Cloud U laws: a realm that writes a price for the crime (a licence, the wood, a hurt) is asked first. Laying hands
	# on the watch is no family's quarrel.
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_for:675")
	var book := RealmLawBook.of(session)
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_for:676")
	var dk := int(e.get("deed_kind", -1))
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_for:677")
	if book == null or dk < 0 or dk >= E.DEED_KINDS.size() or String(s.token(int(e.get("subkind", 0)))) == RESIST_SUBKIND:
		return usual
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_for:679")
	return book.fine(String(E.DEED_KINDS[dk]), usual)


func _usual_fine(ev: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _usual_fine:684")
	var e: Dictionary = s.events.get(ev, {})
	zzt = LoadTrace.zz(zzt, "valley_law.gd _usual_fine:685")
	if String(s.token(int(e.get("subkind", 0)))) == SiegeTurncoat.SUBKIND:
		return SiegeTurncoat.fine_cp()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _usual_fine:687")
	if int(e.get("deed_kind", -1)) == E.deed_kind(&"Arson"):
		if String(s.token(int(e.get("subkind", 0)))) != "granary":
			return ARSON_CP
		var sh := ValleyDeedConsequences.shortage(session, int(session.get(&"active_settlement_id"))) if session != null else {}
		return clampi(int(sh.get("measures", 0)) * int(sh.get("grain_cp", 0)), GRANARY_MIN_CP, GRANARY_MAX_CP)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _usual_fine:692")
	return clampi(int(deeds().dialogue.call(&"arrest_fine", ev)), FINE_MIN_CP, FINE_MAX_CP)


## Cloud X friends: `teller` (a Person), who was there, goes to the captain of the watch and says who did crime `ev`. What
## nobody had a name for has one now; it goes on the sheet like any other and the captain has it from an eyewitness.
## Returns the bounty added, -1 when it is answered, posted already or no crime.
func inform(slot: int, ev: int, teller: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:700")
	if s == null or not s.events.has(ev) or is_answered(slot, ev) or not PeopleSim._is_crime_event(s.events[ev], s):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:702")
	var pid := int(deeds().call(&"person_of", slot))
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:703")
	var e: Dictionary = s.events[ev]
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:704")
	var actors: Array = e.actors
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:705")
	if not actors.any(func(a: Array) -> bool: return int(a[0]) == pid and int(a[1]) == E.R_AGENT):
		actors.push_front([pid, E.R_AGENT])
		e.actors = actors.slice(0, 4)
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:708")
	e.flags = (int(e.flags) & ~E.E_SECRET) | E.E_WITNESSED | E.E_PLAYER_INVOLVED
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:709")
	s._touch("events", ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:710")
	s.add_info(teller, ev, 0, 230, 0, 0, 230)
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:711")
	var captain := int(s.person_by_key(StringName(ValleyDeeds.WATCH_CAPTAIN_KEY)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:712")
	if captain != 0:
		s.add_info(captain, ev, 1, 220, 0, teller, 220)      # he may have heard of it before, without a name
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:714")
	for rec: Dictionary in (deeds().get(&"log") as Array):
		if int(rec.get("event", 0)) == ev:
			rec["identified"] = true
			rec["identified_by"] = [teller]
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:718")
	var added := post_bounty(slot, ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:719")
	if not _hue.has(slot):
		_hue[slot] = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:721")
	(_hue[slot] as Array).append({"guard": ValleyDeeds.WATCH_CAPTAIN_KEY, "ev": ev, "teller": teller})
	zzt = LoadTrace.zz(zzt, "valley_law.gd inform:722")
	return added


## The most the slot can be wanted for: BOUNTY_CAP_CP for its petty crimes, and its grave ones on top (fires, its own town
## stormed: SiegeTurncoat).
func cap_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return BOUNTY_CAP_CP + mini(_grave_cp(open_charges(slot)), GRANARY_MAX_CP)


static func _grave_cp(rows: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var sum := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd _grave_cp:733")
	for ch: Dictionary in rows:
		if String(ch.kind) == "Arson" or String(ch.get("subtype", "")) == SiegeTurncoat.SUBKIND:
			sum += int(ch.bounty)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _grave_cp:736")
	return sum


static func _burnt(rows: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	return rows.any(func(ch: Dictionary) -> bool: return String(ch.kind) == "Arson")


func is_answered(slot: int, ev: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return ev in (_st(slot)["answered"] as Array)


func _mark_answered(slot: int, ev: int) -> void:
	var zzt := Time.get_ticks_usec()
	var a: Array = _st(slot)["answered"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd _mark_answered:749")
	if ev == 0 or ev in a:
		return
	zzt = LoadTrace.zz(zzt, "valley_law.gd _mark_answered:751")
	a.append(ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _mark_answered:752")
	if a.size() > ANSWERED_KEEP:
		a.pop_front()


## A warrant the watch took without a bounty (a victim's report in the night) gets its bounty too.
func sync_warrant(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd sync_warrant:759")
	if d == null or d.get(&"store") == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_law.gd sync_warrant:761")
	var g: Dictionary = d.call(&"arrest_goal", slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd sync_warrant:762")
	if not g.is_empty():
		post_bounty(slot, int(g.cause))


func _crime_ids_for(slot: int, ev: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_ids_for:768")
	var cr: Dictionary = _st(slot)["crimes"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_ids_for:769")
	for k: Variant in cr.keys():
		if int(cr[k]) == ev:
			out.append(int(String(k)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_ids_for:772")
	return out


## Crime event `ev` is answered (a fine paid, a sentence begun, a verdict): its bounty is lifted.
func answer(slot: int, ev: int) -> int:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer:778")
	if c == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer:780")
	return c.trials.resolve_crimes(slot, _crime_ids_for(slot, ev))


func answer_all(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:785")
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:786")
	if c == null or s == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:788")
	var ids: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:789")
	for ch: Dictionary in charges_here(slot):       # another realm's watch still has its own to ask
		ids.append(int(ch.crime_id))
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:791")
	var removed := c.trials.resolve_crimes(slot, ids)
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:792")
	var pid := int(deeds().call(&"person_of", slot))
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:793")
	var evs: Array = s.events.keys()
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:794")
	evs.sort()
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:795")
	for ev: int in evs:
		var e: Dictionary = s.events[ev]
		if int(e.get("kind", -1)) != E.event_kind(&"Deed") or (e.actors as Array).is_empty() or int(e.actors[0][0]) != pid:
			continue
		var dk := int(e.get("deed_kind", -1))
		if dk >= 0 and dk < E.DEED_KINDS.size() and Judge.is_crime(E.DEED_KINDS[dk], s.token(int(e.get("subkind", 0)))) and asked_here(ev):
			PeopleSim._close_warrant(s, ev)
			_mark_answered(slot, ev)          # served: a late report of it is old news (QA R3-C8)
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:803")
	_blaze.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:804")
	_st(slot).erase("word_until")
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_all:805")
	return removed


func bounty(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd bounty:810")
	return int(c.trials.bounty_by_slot.get(slot, 0)) if c != null else 0


## Cloud WE (a stolen horse brought back): the wronged person has their own again and says so. The charge for deed event `ev` is lifted, no
## guard takes a warrant for it and a late report of it is old news.
func forgive(slot: int, ev: int) -> void:
	var zzt := Time.get_ticks_usec()
	if ev == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_law.gd forgive:818")
	answer_charges(slot, open_charges(slot).filter(func(ch: Dictionary) -> bool: return int(ch.ev) == ev))
	zzt = LoadTrace.zz(zzt, "valley_law.gd forgive:819")
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd forgive:820")
	if s != null and s.events.has(ev):
		PeopleSim._close_warrant(s, ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd forgive:822")
	_mark_answered(slot, ev)


## Cloud WE: whether the watch or the court has had its due for deed event `ev` (a fine paid, a sentence begun, a verdict);
## a charge that only wore off (decay) was not answered.
func was_answered(slot: int, ev: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if ev == 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd was_answered:830")
	if is_answered(slot, ev):
		return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd was_answered:832")
	var ids := _crime_ids_for(slot, ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd was_answered:833")
	if ids.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd was_answered:835")
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd was_answered:836")
	for crime: Dictionary in (c.trials.crimes_by_slot.get(slot, []) as Array if c != null else []):
		if int(crime.get("crime_id", 0)) in ids and bool(crime.get("resolved", false)) and int(crime.get("bounty_delta", 0)) > 0:
			return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd was_answered:839")
	return false


# ------------------------------------------------------------------ the one wanted record (AUDIT_1 item 9)

## THE wanted record of `slot` (one record; everything else reads it): TrialSim's bounty and open charges on the
## session's crime models, and the watch's warrant (Belorgard's arrest goal). ValleySurfaces.player_state, the
## Crime screen (TrialSim), the arrest card, the assize and the inn all read this. Never creates the crime models
## (it is read from player_state, which must stay a plain read): without them it is the clean record.
## {wanted, bounty, charges: [{crime_id, ev, kind, bounty}], warrant: bool, guard_name}
func record(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"wanted": false, "bounty": 0, "charges": [], "warrant": false, "guard_name": ""}
	zzt = LoadTrace.zz(zzt, "valley_law.gd record:851")
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd record:852")
	if s == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_law.gd record:854")
	var c: Variant = s.get(&"hub_cc")
	zzt = LoadTrace.zz(zzt, "valley_law.gd record:855")
	if c is CcSession and (c as CcSession).trials != null:
		var tr: TrialSim = (c as CcSession).trials
		out["bounty"] = int(tr.bounty_by_slot.get(slot, 0))
		out["wanted"] = bool(tr.wanted_by_slot.get(slot, false)) or int(out["bounty"]) > 0
		out["charges"] = open_charges(slot) if (c as CcSession).is_slot_active(slot) else []
	zzt = LoadTrace.zz(zzt, "valley_law.gd record:860")
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd record:861")
	if d != null and d.get(&"store") != null:
		var g: Dictionary = d.call(&"arrest_goal", slot)
		if not g.is_empty():
			out["warrant"] = true
			out["wanted"] = true
			out["guard_name"] = String(g.get("guard_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_law.gd record:867")
	return out


## The open charges' crimes in words, the gravest first: "arson and theft".
func charge_words(slot: int, charges: Array = []) -> String:
	var zzt := Time.get_ticks_usec()
	var rows: Array = charges if not charges.is_empty() else charges_here(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_words:873")
	rows = rows.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_words:874")
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.bounty) > int(b.bounty) or (int(a.bounty) == int(b.bounty) and int(a.crime_id) < int(b.crime_id)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_words:875")
	var words: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_words:876")
	for ch: Dictionary in rows:
		var w := charge_word(ch)
		if not (w in words):
			words.append(w)
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_words:880")
	if words.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_words:882")
	if words.size() == 1:
		return String(words[0])
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_words:884")
	return ", ".join(words.slice(0, words.size() - 1)) + " and " + String(words[-1])


## One charge of the sheet (an open_charges row) in words; the deed itself says more than its kind (whom you bribed).
func charge_word(ch: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if String(ch.get("subtype", "")) == RESIST_SUBKIND:
		return ScreenWords.w("valley.law.resisting_the_watch")
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_word:891")
	var subtype := String(ch.get("subtype", ""))
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_word:892")
	var kind := String(ch.kind)
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_word:893")
	if not (subtype in [ESCAPE_SUBKIND, ValleyService.DEED_SUBKIND, "horse"]) and kind != "IllegalCasting":
		var s: Object = store()
		if s != null and s.events.has(int(ch.get("ev", 0))):
			return Judge.charge_word(s, s.events[int(ch.ev)])
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_word:897")
	return _crime_word(kind, subtype)


## A crime of the sheet by its kind alone.
static func _crime_word(kind: String, subtype := "") -> String:
	var zzt := Time.get_ticks_usec()
	if subtype == RESIST_SUBKIND:
		return ScreenWords.w("valley.law.resisting_the_watch")
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_word:904")
	if subtype == BREAK_SUBKIND:
		return EarthWays.word("cell_crime")   # lane DG ways
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_word:906")
	if subtype == ESCAPE_SUBKIND:
		return PrisonBars.word("crime")
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_word:908")
	if kind == "IllegalCasting":            # cloud SK magic
		return MagicLaw.crime_word(subtype)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_word:910")
	if subtype == ValleyService.DEED_SUBKIND:
		return ServiceTerms.words("charge")
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_word:912")
	if subtype == SiegeTurncoat.SUBKIND:
		return SiegeTurncoat.text("charge")
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_word:914")
	if subtype == "horse":
		return ScreenWords.w("valley.law.horse_theft")                     # cloud WE
	zzt = LoadTrace.zz(zzt, "valley_law.gd _crime_word:916")
	return Judge.crime_word(kind)


## What the watch asks to settle the charges on the sheet: their bounties, never above the caps (cap_of).
func fine_due(slot: int, charges: Array = []) -> int:
	var zzt := Time.get_ticks_usec()
	var rows: Array = charges if not charges.is_empty() else charges_here(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_due:922")
	var grave := _grave_cp(rows)
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_due:923")
	var sum := -grave
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_due:924")
	for ch: Dictionary in rows:
		sum += int(ch.bounty)
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_due:926")
	var due := mini(sum, BOUNTY_CAP_CP) + mini(grave, GRANARY_MAX_CP)
	zzt = LoadTrace.zz(zzt, "valley_law.gd fine_due:927")
	return roundi(float(due) * WORD_BROKEN_MULT) if word_broken(slot) else due       # cloud SK act: a word he did not keep


## Every crime of the slot the town can put a name to is on the sheet: a named deed (ValleyDeeds' log) that somebody
## other than its doer remembers (saw it, heard it said, or suffered it: a robbed keeper knows the face across the
## stall, and the watch acts on his word in the night) posts its bounty, once. The arrest card and the assize read
## the sheet after this, so the watch names what you did, arson as much as theft, and a fine or a verdict answers
## everything the watch would come for after it.
func charge_known(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known:937")
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known:938")
	if d == null or s == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known:940")
	var known := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known:941")
	for a: int in (_st(slot)["answered"] as Array):
		known[a] = true
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known:943")
	for k: Variant in (_st(slot)["crimes"] as Dictionary).keys():
		known[int(_st(slot)["crimes"][k])] = true
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known:945")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known:946")
	for rec_v: Variant in (d.get(&"log") as Array):
		var rec: Dictionary = rec_v
		var ev := int(rec.get("event", 0))
		if int(rec.get("slot", -1)) != slot or ev == 0 or known.has(ev) or not bool(rec.get("identified", true)):
			continue
		if not Judge.is_crime(StringName(String(rec.get("kind", ""))), StringName(String(rec.get("subkind", "")))) or not s.events.has(ev):
			continue
		if not PeopleSim._is_crime_event(s.events[ev], s):
			continue                             # lane N: an outlaw's fall or self-defence is no charge (the watch's own rule)
		if _remembered_by_others(s, ev) and post_bounty(slot, ev) >= 0:
			known[ev] = true
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known:958")
	return n


## charge_known as the town's day goes on (ValleyLawLife): once an hour of the game clock a robbed keeper counts the
## till and whoever kept quiet speaks. What is charged so is called to the watch captain, so nobody stands on the
## sheet with no one coming for them. What a bystander saw was charged when it was seen (on_deed, watch_blaze).
func charge_known_live(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known_live:966")
	if d == null or d.get(&"store") == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known_live:968")
	var sig := [now_tick() / 60, d.get(&"store").get_instance_id()]
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known_live:969")
	if _known_sig.get(slot, []) == sig:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known_live:971")
	var first := not _known_sig.has(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known_live:972")
	_known_sig[slot] = sig
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known_live:973")
	var n := charge_known(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known_live:974")
	if not first:
		for ch: Dictionary in open_charges(slot):
			if int(ch.ev) != 0 and not planted_no_word and not watch_told(int(ch.ev)) and not _called(slot, int(ch.ev)):
				if not _hue.has(slot):
					_hue[slot] = []
				var captain := captain_key(int(ch.ev))
				if captain != "":
					(_hue[slot] as Array).append({"guard": captain, "ev": int(ch.ev), "teller": _teller_of(int(ch.ev))})
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_known_live:982")
	return n


static var planted_no_word := false          # tests only (test_w_watch_comes): nobody carries it, as before


## Has anybody of the watch heard of crime `ev`? A theft a bystander saw with no guard within HUE_M was charged there and then,
## but told to nobody, and the hour's look passed it by because it stood on the sheet: "Guards!", and nobody came until the
## night's report (QA, 2026-12-23). So the hour asks this of every open charge, and whoever saw it carries it to the captain.
func watch_told(ev: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_told:993")
	if s == null or not s.events.has(ev):
		return true          # nothing there to tell
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_told:995")
	for id: int in s.persons.keys():
		if s.token(int(s.persons[id].role)) == &"role.guard" and not (s.info_row(id, ev) as Dictionary).is_empty():
			return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd watch_told:998")
	return false


func _called(slot: int, ev: int) -> bool:
	var zzt := Time.get_ticks_usec()
	for h: Dictionary in _hue.get(slot, []):
		if int(h.ev) == ev:
			return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd _called:1005")
	return false


## Who carries crime `ev` to the watch: its victim if they know of it, else the first of the town who does.
func _teller_of(ev: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _teller_of:1011")
	var ids: Array = s.persons.keys()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _teller_of:1012")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _teller_of:1013")
	var victim := PeopleSim._actor(s.events[ev], E.R_VICTIM)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _teller_of:1014")
	if victim != 0 and not (s.info_row(victim, ev) as Dictionary).is_empty() and not PeopleSim.keeps_quiet(s, victim, ev):
		return victim
	zzt = LoadTrace.zz(zzt, "valley_law.gd _teller_of:1016")
	for id: int in ids:
		if not s.is_player(id) and not (s.info_row(id, ev) as Dictionary).is_empty() and not PeopleSim.keeps_quiet(s, id, ev):
			return id
	zzt = LoadTrace.zz(zzt, "valley_law.gd _teller_of:1019")
	return 0


static func _remembered_by_others(s: Object, ev: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = s.events[ev]
	zzt = LoadTrace.zz(zzt, "valley_law.gd _remembered_by_others:1024")
	var agent := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd _remembered_by_others:1025")
	for a: Variant in (e.get("actors", []) as Array):
		if int((a as Array)[1]) == E.R_AGENT:
			agent = int((a as Array)[0])
	zzt = LoadTrace.zz(zzt, "valley_law.gd _remembered_by_others:1028")
	var ids: Array = s.persons.keys()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _remembered_by_others:1029")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _remembered_by_others:1030")
	for id: int in ids:
		if id == agent or s.is_player(id) or PeopleSim.keeps_quiet(s, id, ev):
			continue
		if not (s.info_row(id, ev) as Dictionary).is_empty():
			return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd _remembered_by_others:1035")
	return false


## The charges on the sheet are answered (a fine paid to the watch, the assize, a sentence): exactly these crimes are
## resolved, their bounty lifted and every warrant for them closed (no guard takes one for them again).
func answer_charges(slot: int, charges: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_charges:1042")
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_charges:1043")
	if c == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_charges:1045")
	var ids: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_charges:1046")
	for ch: Dictionary in charges:
		ids.append(int(ch.crime_id))
		if int(ch.get("ev", 0)) != 0 and s != null:
			PeopleSim._close_warrant(s, int(ch.ev))
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_charges:1050")
	_st(slot).erase("word_until")
	zzt = LoadTrace.zz(zzt, "valley_law.gd answer_charges:1051")
	return c.trials.resolve_crimes(slot, ids)


## Resisting the watch (the arrest card's "Resist"): an assault on the guard, charged like any crime (on the sheet,
## with its own bounty), and the guard's blow lands (RESIST_BLOW_HP, never below 1 hp). The warrant stands and he
## keeps after you; the inn will not give a wanted man a room. Returns {ok, added, bounty, hp, line}.
func resist(slot: int, guard_id: int, pos: Vector3, observers: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1059")
	if d == null or guard_id == 0:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1061")
	var b0 := bounty(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1062")
	var rec: Dictionary = d.call(&"record", slot, &"Assault", {"victim": guard_id, "pos": pos, "observers": observers,
		"magnitude": 1.0, "subkind": RESIST_SUBKIND, "place_key": "market"})
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1064")
	var ev := int(rec.get("event", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1065")
	var added := post_bounty(slot, ev) if ev != 0 else -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1066")
	if added < 0:
		added = maxi(0, bounty(slot) - b0)        # on_deed already posted it (a witness saw it)
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1068")
	var hp := -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1069")
	var surf: Variant = session.get(&"surfaces") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1070")
	if surf is ValleySurfaces and (surf as ValleySurfaces).has_player(slot):
		var cur := int((surf as ValleySurfaces).player_state(slot).get("hp", 100))
		(surf as ValleySurfaces).set_hp(slot, maxi(1, cur - RESIST_BLOW_HP))
		hp = int((surf as ValleySurfaces).player_state(slot).get("hp", 100))
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1074")
	var line := ScreenWords.w("valley.law.you_shove_the_guard_off_and_he", {"bounty": int(bounty(slot)), "coin_word": COIN_WORD})
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1075")
	_journal(slot, ScreenWords.w("valley.law.resisted_the_watch"), line)
	zzt = LoadTrace.zz(zzt, "valley_law.gd resist:1076")
	return {"ok": true, "added": added, "bounty": bounty(slot), "hp": hp, "event": ev, "line": line}


## Whether the inn turns the slot away: a guard holds a warrant on you and you are not hidden by a disguise. The
## arrest card comes instead of a night's sleep.
func refuses_rest(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd refuses_rest:1083")
	if d == null or d.get(&"store") == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd refuses_rest:1085")
	var book := RealmLawBook.of(session)
	zzt = LoadTrace.zz(zzt, "valley_law.gd refuses_rest:1086")
	if book != null and book.stands("guest_right"):
		return false                              # cloud U laws: nobody is taken from under an inn's roof
	zzt = LoadTrace.zz(zzt, "valley_law.gd refuses_rest:1088")
	return wanted_here(slot)


## Whether the watch where he stands holds a warrant for him and his hood does not hide him: what a keeper goes by
## (ValleyRegard.keeper_manner), guest-right or none: that law keeps the watch from an inn's beds, not a tradesman from knowing him.
func wanted_here(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd wanted_here:1095")
	return d != null and d.get(&"store") != null and bool((d.call(&"arrest_goal", slot) as Dictionary).get("here", false)) and not disguised(slot)


## The road watch's patrol (ValleyRoadTravel) settles the whole record: after the road's own fines are paid, what
## is left of the bounty (every open charge, in any court) is paid from the purse and answered, and the warrants for
## them close. Returns what was paid (cp), -1 when the purse is short.
func settle(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1103")
	if c == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1105")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1106")
	var ids: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1107")
	var cr: Dictionary = _st(slot)["crimes"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1108")
	for c_v: Variant in (c.trials.crimes_by_slot.get(slot, []) as Array):
		var crime: Dictionary = c_v
		if bool(crime.get("resolved", false)):
			continue
		ids.append(int(crime.crime_id))
		rows.append({"crime_id": int(crime.crime_id), "ev": int(cr.get(str(int(crime.crime_id)), 0)), "kind": String(crime.deed_kind),
			"subtype": String(crime.get("subtype", "")), "bounty": int(crime.bounty_delta)})
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1115")
	var due := mini(bounty(slot), cap_of(slot)) if not rows.is_empty() else 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1116")
	if rows.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1118")
	if purse(slot) < due:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1120")
	if due > 0:
		pay(slot, -due)
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1122")
	answer_charges(slot, rows)
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1123")
	c.trials.bounty_by_slot[slot] = 0 if (c.trials.exiled_factions_by_slot.get(slot, []) as Array).is_empty() else int(c.trials.bounty_by_slot.get(slot, 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1124")
	_journal(slot, ScreenWords.w("valley.law.paid_the_watch"), ScreenWords.w("valley.law.you_paid_and_the_charges_of_are", {"due": due, "coin_word": COIN_WORD, "charge_words": charge_words(slot, rows)}))
	zzt = LoadTrace.zz(zzt, "valley_law.gd settle:1125")
	return due


## The sum of ValleySurfaces' unpaid fines on the slot's name (a bailiff's fine, a loan in default).
func posted_fines(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd posted_fines:1131")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd posted_fines:1132")
	if not (surf is ValleySurfaces) or not (surf as ValleySurfaces).has_player(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd posted_fines:1134")
	var sum := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd posted_fines:1135")
	for f: Variant in ((surf as ValleySurfaces).player_state(slot).get("fines", []) as Array):
		if f is Dictionary and not bool((f as Dictionary).get("paid", false)):
			sum += int((f as Dictionary).get("amount", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd posted_fines:1138")
	return sum


## Pays every fine posted on the slot's name through the bus (each mirrored charge in the one record is answered).
func pay_posted(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var due := posted_fines(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay_posted:1144")
	if due <= 0:
		return {"ok": false, "line": ScreenWords.w("valley.law.nothing_is_posted_on_your_name")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay_posted:1146")
	if purse(slot) < due:
		return {"ok": false, "line": ScreenWords.w("valley.law.the_clerk_wants_you_have", {"due": due, "coin_word": COIN_WORD, "purse": int(purse(slot))})}
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay_posted:1148")
	var surf: ValleySurfaces = session.get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay_posted:1149")
	for f: Variant in (surf.player_state(slot).get("fines", []) as Array):
		if f is Dictionary and not bool((f as Dictionary).get("paid", false)):
			surf.submit(slot, &"pay", {"kind": &"fine", "fine_id": int((f as Dictionary)["id"])})
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay_posted:1152")
	surf.flush()
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay_posted:1153")
	reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay_posted:1154")
	var line := ScreenWords.w("valley.law.you_count_onto_the_clerks_table", {"due": due, "coin_word": COIN_WORD})
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay_posted:1155")
	_journal(slot, ScreenWords.w("valley.law.paid_what_was_posted"), line)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pay_posted:1156")
	return {"ok": true, "paid": due, "line": line}


## ValleySurfaces' fines (the bailiff's and the road watch's list) are mirrored into the one record: a fine issued is
## a charge in its court with its amount as bounty, a fine paid answers it, a fine resisted raises it.
func on_fine(slot: int, op: StringName, fine: Dictionary, extra: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_fine:1163")
	if c == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_fine:1165")
	var tag := "fine:%d" % int(fine.get("id", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_fine:1166")
	match op:
		&"issued":
			c.trials.record_crime(slot, {"deed_kind": "Fine", "subtype": tag, "faction_id": String(fine.get("jurisdiction", JURISDICTION)),  # l10n: ok (a deed's kind in the rules)
				"bounty_delta": maxi(0, int(fine.get("amount", 0))), "tick": now_tick(), "traced": true, "witness_ids": []})
		&"paid", &"resisted":
			for c_v: Variant in (c.trials.crimes_by_slot.get(slot, []) as Array):
				var crime: Dictionary = c_v
				if bool(crime.get("resolved", false)) or String(crime.get("subtype", "")) != tag:
					continue
				if op == &"paid":
					c.trials.resolve_crimes(slot, [int(crime.crime_id)])
				else:
					crime["bounty_delta"] = int(crime.bounty_delta) + extra
					crime["fine_cp"] = int(crime.bounty_delta)
					c.trials.bounty_by_slot[slot] = int(c.trials.bounty_by_slot.get(slot, 0)) + extra
					c.trials.wanted_by_slot[slot] = true
				break


## Open crimes of the slot in the court's jurisdiction, in every town: [{crime_id, ev, kind, subtype, bounty, sid, town (done in)}].
func open_charges(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd open_charges:1188")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd open_charges:1189")
	if c == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_law.gd open_charges:1191")
	var cr: Dictionary = _st(slot)["crimes"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd open_charges:1192")
	for c_v: Variant in (c.trials.crimes_by_slot.get(slot, []) as Array):
		var crime: Dictionary = c_v
		if bool(crime.get("resolved", false)) or String(crime.get("faction_id", "")) != JURISDICTION:
			continue
		var at := town_of(int(cr.get(str(int(crime.crime_id)), 0)))
		out.append({"crime_id": int(crime.crime_id), "ev": int(cr.get(str(int(crime.crime_id)), 0)),
			"kind": String(crime.deed_kind), "subtype": String(crime.get("subtype", "")), "bounty": int(crime.bounty_delta),
			"sid": int(at.sid), "town": String(at.name)})
	zzt = LoadTrace.zz(zzt, "valley_law.gd open_charges:1200")
	return out


## "theft (30), in Ashby": a charge as the sheet reads it; the town is named when it is not the one he stands in.
func charge_line(ch: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s (%d)" % [charge_word(ch), int(ch.bounty)] \
		+ (", in %s" % String(ch.town) if int(ch.ev) != 0 and int(ch.sid) != here_sid() else "")


## Whether the watch leaves the player be: serving a sentence, standing trial, or under a disguise the warrant's
## guard has not seen through. A guard within IDENTIFY_M sees through it (and then comes).
func holds_watch(slot: int, player_pos: Vector3, guard_pos: Vector3 = Vector3.INF) -> bool:
	var zzt := Time.get_ticks_usec()
	if serving(slot):
		return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd holds_watch:1214")
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd holds_watch:1215")
	if c == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd holds_watch:1217")
	if c.trials.active_trials_by_slot.has(slot):
		return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd holds_watch:1219")
	if word_holds(slot):
		return true                             # cloud SK act: charm.act_word
	zzt = LoadTrace.zz(zzt, "valley_law.gd holds_watch:1221")
	if not disguised(slot):
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd holds_watch:1223")
	if guard_pos != Vector3.INF and player_pos != Vector3.INF \
			and Vector2(guard_pos.x - player_pos.x, guard_pos.z - player_pos.z).length() <= hood_m(slot):
		c.disguise.mark_blown(slot)
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd holds_watch:1227")
	return true


# ------------------------------------------------------------------ cloud SK act (charm.act_word): his word to the watch

const WORD_MINUTES := 1440
## What a guard takes nobody's word for.
const WORD_NOT_FOR: Array[String] = ["Kill", "Murder", "Arson", "Assault"]    # l10n: ok (kinds of a charge, compared, never shown)
const WORD_BROKEN_MULT := 1.25

## Whether the guard would let him go on his word: the act chosen, none given for these charges yet, nobody hurt or burnt.
func may_give_word(slot: int, charges: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	if owed_hours(slot) > 0 or not SkActs.has_act(session, slot, "charm.act_word") or int(_st(slot).get("word_until", 0)) != 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_law.gd may_give_word:1241")
	return charges.all(func(c: Dictionary) -> bool: return not WORD_NOT_FOR.has(String(c.get("kind", ""))) and String(c.get("subtype", "")) != SiegeTurncoat.SUBKIND)


## He is let go until the same hour tomorrow, to come and pay (at the assize, or the next guard). Not come by then, the
## fine is a quarter more and no guard takes his word again until it is settled.
func give_word(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_st(slot)["word_until"] = now_tick() + WORD_MINUTES


func word_holds(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return now_tick() < int(_st(slot).get("word_until", 0))


func word_broken(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var t := int(_st(slot).get("word_until", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd word_broken:1256")
	return t != 0 and now_tick() >= t


func on_arrest(slot: int, r: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = r.get("guard", {})
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_arrest:1261")
	var cause := int(g.get("cause", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_arrest:1262")
	match String(r.get("outcome", "")):
		"fined":
			# The fine was the charge sheet's (ValleyDeeds.arrest_choice): it answers exactly the charges named on the
			# card, and the warrant's own crime with them.
			var sheet: Array = r.get("charges", [])
			if sheet.is_empty():
				answer(slot, cause)
			else:
				answer_charges(slot, sheet)
			return {"ok": true, "fined": int(r.get("fine", 0))}
		"jailed":
			# Going quietly answers every charge the watch holds: each crime of the player Belorgard remembers is
			# dealt with (no guard takes a warrant for it after) and every open bounty is lifted. The bread a fire burnt is
			# paid for behind bars as it is at the guard's hand.
			var held := open_charges(slot)
			var owed := mini(_grave_cp(held), GRANARY_MAX_CP)
			answer_all(slot)
			hold_back_bread(slot, owed, _burnt(held))
			var hours := sentence_hours(slot, int(r.get("fine", 20)))
			return start_sentence(slot, hours, ScreenWords.w("valley.law.taken_by_of_the_watch", {"guard_name": String(g.get("guard_name", ScreenWords.w("valley.law.the_watch")))}), cause)
	zzt = LoadTrace.zz(zzt, "valley_law.gd on_arrest:1282")
	return {"ok": false}


## Cloud X (G053's neighbour): the watch keeps back `owed` for the bread somebody burnt, out of the purse and, for what the
## purse has not, out of the grain in the pack at what the town pays for it now. Going quietly into the cell used to leave
## him all that the fire had earned (+203 against -97 for the fine, lane W). What he has not got is not asked twice.
## Not `burnt` (his grave charge is the storm of his own town, cloud U): coin alone, and other words.
## Returns {paid, grain}: coin taken, measures taken.
func hold_back_bread(slot: int, owed: int, burnt := true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var paid := clampi(owed, 0, maxi(0, purse(slot)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd hold_back_bread:1292")
	var left := maxi(0, owed) - paid
	zzt = LoadTrace.zz(zzt, "valley_law.gd hold_back_bread:1293")
	if paid > 0:
		pay(slot, -paid)
	zzt = LoadTrace.zz(zzt, "valley_law.gd hold_back_bread:1295")
	var taken := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd hold_back_bread:1296")
	var surf: Variant = session.get(&"surfaces") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd hold_back_bread:1297")
	if burnt and left > 0 and surf is ValleySurfaces and (surf as ValleySurfaces).has_player(slot):
		var have := (surf as ValleySurfaces).goods_of(slot, &"grain")
		var worth := maxi(1, int(ValleyDeedConsequences.shortage(session, int(session.get(&"active_settlement_id"))).get("grain_cp", 1)))
		taken = mini(have, ceili(float(left) / float(worth)))
		if taken > 0:
			(surf as ValleySurfaces).credit_goods(slot, &"grain", -taken)
			reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd hold_back_bread:1304")
	if paid > 0 or taken > 0:
		var what: Array[String] = []
		if paid > 0:
			what.append(VoiceWords.money(paid))
		if taken > 0:
			what.append(ScreenWords.w("valley.law.measures_of_grain", {"measures": VoiceWords.count(taken, "measure")}))
		if burnt:
			_journal(slot, ScreenWords.w("valley.law.bread_for_the_town"), ScreenWords.w("valley.law.the_watch_keeps_back_for_bread", {"what": " and ".join(what)}))
		else:
			_journal(slot, ScreenWords.w("valley.law.paid_to_the_town"), ScreenWords.w("valley.law.the_watch_keeps_back_for_storm", {"what": " and ".join(what)}))
	zzt = LoadTrace.zz(zzt, "valley_law.gd hold_back_bread:1314")
	return {"paid": paid, "grain": taken}


## The lock-up's hours for going quietly on a fine of `fine` (fine / 2, bounded; cloud SK: x roguery.sentence_mult).
func sentence_hours(slot: int, fine: int) -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(roundi(float(fine) / 2.0 * _fx(slot, "roguery.sentence_mult", 1.0)), SENTENCE_MIN_H, SENTENCE_MAX_H)


# ------------------------------------------------------------------ the cell

## Penance (for cloud CT's temple; ledger A48): the town's book of his infamy (PersonStore) is lowered, once in ATONE_DAYS and
## by ATONE_MOST at most, and never while a crime of his stands open or a sentence runs: it touches no bounty, no charge and no
## sentence. `share` 0..1: how much of ATONE_MOST the penance was worth. {ok, why: "" | "nobody" | "clean" | "open" | "serving"
## | "early", lowered (0..1 of infamy), left, days (till it may be done again)}. The words are the asker's.
const ATONE_DAYS := 7
const ATONE_MOST := 0.10

func atone_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone_state:1333")
	var st: Object = d.get(&"store") if d != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone_state:1334")
	var me := int(d.call(&"person_of", slot)) if st != null else 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone_state:1335")
	if me == 0 or not (st.get(&"persons") as Dictionary).has(me):
		return {"ok": false, "why": "nobody", "left": 0.0, "days": 0}
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone_state:1337")
	var inf := float(int((st.get(&"persons") as Dictionary)[me].infamy)) / float(ValleyDeeds.E.FX_ONE)
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone_state:1338")
	var wait := maxi(0, int(_st(slot).get("atoned_day", -ATONE_DAYS)) + ATONE_DAYS - now_tick() / 1440)
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone_state:1339")
	var why := "clean" if inf <= 0.0 else ("serving" if serving(slot) else ("open" if not open_charges(slot).is_empty() else ("early" if wait > 0 else "")))
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone_state:1340")
	return {"ok": why == "", "why": why, "left": inf, "days": wait, "person": me}


func atone(slot: int, share := 1.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := atone_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1345")
	a["lowered"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1346")
	if not bool(a["ok"]) or share <= 0.0:
		return a
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1348")
	var st: Object = deeds().get(&"store")
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1349")
	var p: Dictionary = (st.get(&"persons") as Dictionary)[int(a["person"])]
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1350")
	var less := mini(int(p.infamy), int(ATONE_MOST * clampf(share, 0.0, 1.0) * ValleyDeeds.E.FX_ONE))
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1351")
	p.infamy = int(p.infamy) - less
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1352")
	st.call(&"_touch", "persons", int(a["person"]))
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1353")
	_st(slot)["atoned_day"] = now_tick() / 1440
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1354")
	a.merge({"lowered": float(less) / float(ValleyDeeds.E.FX_ONE), "left": float(int(p.infamy)) / float(ValleyDeeds.E.FX_ONE), "days": ATONE_DAYS}, true)
	zzt = LoadTrace.zz(zzt, "valley_law.gd atone:1355")
	return a


func serving(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return not (_st(slot)["sentence"] as Dictionary).is_empty()


func sentence(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_st(slot)["sentence"] as Dictionary).duplicate(true)


func minutes_left(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sn: Dictionary = _st(slot)["sentence"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd minutes_left:1368")
	return maxi(0, int(sn.get("release_tick", 0)) - now_tick()) if not sn.is_empty() else 0


## Locks the slot up for `hours` of the game clock: the pack's goods and wares are held by the watch, the disguise is
## taken. ValleyLawLife puts the body in the cell.
func start_sentence(slot: int, hours: int, reason: String, cause: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if serving(slot):
		return {"ok": false, "error": "already serving"}
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1376")
	var owed: Dictionary = _st(slot)["owed"]            # cloud SK magic: what he broke out of is served with it
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1377")
	hours = clampi(hours + owed_hours(slot), 1, SENTENCE_MAX_H)
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1378")
	var held_inv: Dictionary = (owed.get("held_inv", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1379")
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1380")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1381")
	if surf is ValleySurfaces and (surf as ValleySurfaces).has_player(slot):
		var inv: Dictionary = (surf as ValleySurfaces).player_state(slot).get("inventory", {})
		var goods: Array = inv.keys()
		goods.sort()
		for gd: Variant in goods:
			var n := int(inv[gd])
			if n > 0:
				held_inv[String(gd)] = int(held_inv.get(String(gd), 0)) + n
				(surf as ValleySurfaces).credit_goods(slot, StringName(String(gd)), -n)
		var pv: Variant = s.get(&"purse")
		if pv is ValleyPurse:
			(pv as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1393")
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1394")
	if c != null:
		c.disguise.clear_disguise(slot)
	# The wares go out of the one inventory into the watch's keeping (goods rows, marks kept) until the release.
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1397")
	var held_goods: Array = (owed.get("held_goods", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1398")
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1399")
	if led != null:
		held_goods.append_array(led.take_goods(slot, GOODS_ID, led.goods_count(slot, GOODS_ID)))
		for id: String in _stolen_ids(led, slot):
			held_goods.append_array(led.take_goods(slot, id, led.goods_count(slot, id, "", 1), "", 1))
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1403")
	_st(slot)["owed"] = {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1404")
	var now := now_tick()
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1405")
	_st(slot)["sentence"] = {"start_tick": now, "release_tick": now + hours * 60, "hours": hours, "reason": reason,
		"cause": cause, "sid": here_sid(), "held_inv": held_inv, "held_goods": held_goods}
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1407")
	_journal(slot, ScreenWords.w("valley.law.locked_up"), ScreenWords.w("valley.law.you_were_locked_up_for_hours", {"hours": hours, "reason": reason}) if here_sid() == 0
		else ScreenWords.w("valley.law.you_were_locked_up_in_for_hours", {"town": here_name(), "hours": hours, "reason": reason}))
	zzt = LoadTrace.zz(zzt, "valley_law.gd start_sentence:1409")
	return {"ok": true, "hours": hours, "held_inv": held_inv.duplicate(), "held_items": held_count(slot)}


## How many wares the watch holds for the slot (0 when not serving).
func held_count(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd held_count:1415")
	for r: Variant in ((_st(slot)["sentence"] as Dictionary).get("held_goods", []) as Array):
		n += int((r as Dictionary).get("count", 0)) if r is Dictionary else 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd held_count:1417")
	return n


# lane DG ways: the lock-up broken out of (EarthWaysCell)

## Whether the watch holds anything of the slot's.
func held_any(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return serving(slot) and (held_count(slot) > 0 or not ((_st(slot)["sentence"] as Dictionary).get("held_inv", {}) as Dictionary).is_empty())


## `h` hours more to sit, never past `max_left` hours from now.
func add_hours(slot: int, h: int, max_left: int) -> void:
	var zzt := Time.get_ticks_usec()
	if serving(slot) and h > 0:
		var sn: Dictionary = _st(slot)["sentence"]
		sn["release_tick"] = clampi(int(sn.release_tick) + h * 60, now_tick(), now_tick() + max_left * 60)


## Out under the bars: the sentence stops and its remainder is owed, as by `break_out` below; without `pack` what the
## watch holds stays with the watch until he is let out for good. Nobody has missed him yet: `charge_break` comes later.
func dig_out(slot: int, pack: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not serving(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd dig_out:1439")
	var sn: Dictionary = _st(slot)["sentence"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd dig_out:1440")
	_st(slot)["owed"] = {"minutes": maxi(1, minutes_left(slot)), "held_inv": {} if pack else sn.get("held_inv", {}), "held_goods": [] if pack else sn.get("held_goods", [])}
	zzt = LoadTrace.zz(zzt, "valley_law.gd dig_out:1441")
	if not pack:
		sn["held_inv"] = {}
		sn["held_goods"] = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd dig_out:1444")
	sn["hours"] = 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd dig_out:1445")
	sn["broke_out"] = true
	zzt = LoadTrace.zz(zzt, "valley_law.gd dig_out:1446")
	return release(slot, true)


## The round finds the cell empty: a crime of its own on the sheet, and the watch captain has the name.
func charge_break(slot: int, pos: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_break:1452")
	if d == null:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_break:1454")
	var rec: Dictionary = d.call(&"record", slot, &"LockPicked", {"pos": pos, "observers": [], "magnitude": 1.0, "subkind": BREAK_SUBKIND, "place_key": "market"})
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_break:1455")
	var ev := int(rec.get("event", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_break:1456")
	if ev == 0:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_break:1458")
	var added := post_bounty(slot, ev)
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_break:1459")
	if not _hue.has(slot):
		_hue[slot] = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_break:1461")
	(_hue[slot] as Array).append({"guard": ValleyDeeds.WATCH_CAPTAIN_KEY, "ev": ev, "teller": int(store().person_by_key(StringName(ValleyDeeds.WATCH_CAPTAIN_KEY)))})
	zzt = LoadTrace.zz(zzt, "valley_law.gd charge_break:1462")
	return added


## Lets the slot out when the time is served (or `force`): the held goods and his own wares come back; what bears the
## stolen mark stays with the watch, for whoever lost it (QA audit 3: given back, theft paid). {} when not due.
func release(slot: int, force := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1469")
	var sn: Dictionary = st["sentence"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1470")
	if sn.is_empty() or (not force and now_tick() < int(sn.get("release_tick", 0))):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1472")
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1473")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1474")
	var held_inv: Dictionary = sn.get("held_inv", {})
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1475")
	if surf is ValleySurfaces and (surf as ValleySurfaces).has_player(slot):
		for gd: Variant in held_inv.keys():
			(surf as ValleySurfaces).credit_goods(slot, StringName(String(gd)), int(held_inv[gd]))
		var pv: Variant = s.get(&"purse")
		if pv is ValleyPurse:
			(pv as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1481")
	var back := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1482")
	var kept := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1483")
	var own: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1484")
	for r: Variant in (sn.get("held_goods", []) as Array):
		if r is Dictionary and bool((r as Dictionary).get("stolen", false)) and not bool(sn.get("broke_out", false)):   # lane DG ways: who takes his pack off the peg takes all of it
			kept += int((r as Dictionary).get("count", 0))
		else:
			own.append(r)
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1489")
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1490")
	if led != null:
		back = led.put_goods_rows(slot, own)
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1492")
	_at_large(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1493")
	st["served_h"] = int(st["served_h"]) + int(sn.get("hours", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1494")
	st["sentence"] = {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1495")
	if not bool(sn.get("broke_out", false)):   # lane DG ways
		_journal(slot, ScreenWords.w("valley.law.let_out"), ScreenWords.w("valley.law.you_served_your_time_and_the") + (ScreenWords.w("valley.law.they_gave_back_what_they_held") if kept == 0
			else ScreenWords.w("valley.law.they_gave_back_what_was_yours")))
	zzt = LoadTrace.zz(zzt, "valley_law.gd release:1498")
	return {"ok": true, "held_inv": held_inv.duplicate(), "items_back": back, "items_kept": kept, "hours": int(sn.get("hours", 0))}


## The people's own record of him: no captive any more.
func _at_large(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var stp: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _at_large:1504")
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd _at_large:1505")
	var pid := int(d.call(&"person_of", slot)) if d != null else 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd _at_large:1506")
	if stp != null and stp.persons.has(pid):
		stp.persons[pid].flags = int(stp.persons[pid].flags) & ~E.P_CAPTIVE
		stp.persons[pid].location = int(stp.venue)
		stp._touch("persons", pid)


# ------------------------------------------------------------------ out through the bars (cloud SK magic, PrisonBars)

## Hours of the sentence he broke out of that are still owed, rounded up; 0 when none are.
func owed_hours(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return ceili(float(int((_st(slot)["owed"] as Dictionary).get("minutes", 0))) / 60.0)


## How far the bars are eaten through (0 sound), and until which tick the guard stays at the rail.
func bars(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sn: Dictionary = _st(slot)["sentence"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd bars:1522")
	return {"eaten": int(sn.get("bars", 0)), "watched": int(sn.get("watched", 0))}


func eat_bar(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sn: Dictionary = _st(slot)["sentence"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd eat_bar:1527")
	if sn.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd eat_bar:1529")
	sn["bars"] = int(sn.get("bars", 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_law.gd eat_bar:1530")
	return int(sn["bars"])


## Caught at the bars: they are mended, the time grows, and the guard stays at the rail a while.
func caught_at_bars(slot: int, more_hours: int, watch_hours: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sn: Dictionary = _st(slot)["sentence"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd caught_at_bars:1536")
	if sn.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_law.gd caught_at_bars:1538")
	sn["bars"] = 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd caught_at_bars:1539")
	sn["watched"] = now_tick() + watch_hours * 60
	zzt = LoadTrace.zz(zzt, "valley_law.gd caught_at_bars:1540")
	sn["release_tick"] = int(sn.release_tick) + more_hours * 60
	zzt = LoadTrace.zz(zzt, "valley_law.gd caught_at_bars:1541")
	sn["hours"] = int(sn.get("hours", 0)) + more_hours
	zzt = LoadTrace.zz(zzt, "valley_law.gd caught_at_bars:1542")
	_journal(slot, ScreenWords.w("valley.law.caught_at_the_bars"), ScreenWords.w("valley.law.the_guard_caught_you_at_the_bars", {"hours": more_hours}))


## He is out before his time: the sentence stops, its remainder and what the watch holds are owed (start_sentence takes
## them up again), and the breakout is a crime on the one sheet, cried to the watch captain. `pos`: the lock-up.
func break_out(slot: int, pos: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1549")
	var sn: Dictionary = st["sentence"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1550")
	if sn.is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1552")
	st["owed"] = {"minutes": maxi(1, minutes_left(slot)), "held_inv": sn.get("held_inv", {}), "held_goods": sn.get("held_goods", [])}
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1553")
	st["served_h"] = int(st["served_h"]) + maxi(0, now_tick() - int(sn.get("start_tick", 0))) / 60
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1554")
	st["sentence"] = {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1555")
	_at_large(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1556")
	var ev := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1557")
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1558")
	if d != null:
		var rec: Dictionary = d.call(&"record", slot, &"Vandalism", {"pos": pos, "observers": [], "magnitude": 1.0,
			"subkind": ESCAPE_SUBKIND, "place_key": "market"})
		ev = int(rec.get("event", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1562")
	if ev != 0:
		post_bounty(slot, ev)                           # they know well enough whose cell it was
		if not _hue.has(slot):
			_hue[slot] = []
		var s: Object = store()
		(_hue[slot] as Array).append({"guard": ValleyDeeds.WATCH_CAPTAIN_KEY, "ev": ev, "teller": int(s.person_by_key(StringName(ValleyDeeds.WATCH_CAPTAIN_KEY)))})
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1568")
	_journal(slot, ScreenWords.w("valley.law.out_through_the_bars"), PrisonBars.word("journal", {"hours": owed_hours(slot)}))
	zzt = LoadTrace.zz(zzt, "valley_law.gd break_out:1569")
	return {"ok": true, "event": ev, "owed_h": owed_hours(slot), "bounty": bounty(slot)}


## He goes back of his own will: every charge is answered, as by going quietly, and the rest is served.
func give_up(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if owed_hours(slot) <= 0:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_law.gd give_up:1576")
	answer_all(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd give_up:1577")
	return start_sentence(slot, 0, ScreenWords.w("valley.law.back_to_serve_what_you_broke_out"))


## A save from before cloud W kept the watch's hold as UnderworldSim item dictionaries (`held_items`): each becomes
## one GOODS_ID goods row with its stolen mark.
static func _held_rows_of_items(items: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var n_st := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd _held_rows_of_items:1584")
	var n_ok := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd _held_rows_of_items:1585")
	for it_v: Variant in items:
		if it_v is Dictionary and String((it_v as Dictionary).get("item_id", "")) != "":
			if bool((it_v as Dictionary).get("stolen", false)):
				n_st += 1
			else:
				n_ok += 1
	zzt = LoadTrace.zz(zzt, "valley_law.gd _held_rows_of_items:1591")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd _held_rows_of_items:1592")
	if n_ok > 0:
		rows.append(_goods_row(n_ok, false))
	zzt = LoadTrace.zz(zzt, "valley_law.gd _held_rows_of_items:1594")
	if n_st > 0:
		rows.append(_goods_row(n_st, true))
	zzt = LoadTrace.zz(zzt, "valley_law.gd _held_rows_of_items:1596")
	return rows


static func _goods_row(n: int, stolen: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := {"id": GOODS_ID, "count": n, "freshness_state": "fresh", "quality_band": "common",
		"unit_kg": ItemLedger.GOODS_DEFAULT_UNIT_KG, "src": GOODS_SRC}
	zzt = LoadTrace.zz(zzt, "valley_law.gd _goods_row:1602")
	if stolen:
		r["stolen"] = true
	zzt = LoadTrace.zz(zzt, "valley_law.gd _goods_row:1604")
	return r


## A saved goods row restored (ints after a JSON round trip; only the keys a goods row has).
static func _clean_row(r: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if String(r.get("id", "")) == "" or int(r.get("count", 0)) <= 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd _clean_row:1611")
	var out := {"id": String(r.id), "count": int(r.count), "freshness_state": String(r.get("freshness_state", "fresh")),
		"quality_band": String(r.get("quality_band", "common")), "unit_kg": float(r.get("unit_kg", ItemLedger.GOODS_DEFAULT_UNIT_KG))}
	zzt = LoadTrace.zz(zzt, "valley_law.gd _clean_row:1613")
	if bool(r.get("stolen", false)):
		out["stolen"] = true
	zzt = LoadTrace.zz(zzt, "valley_law.gd _clean_row:1615")
	if r.has("fresh_tick"):
		out["fresh_tick"] = int(r.fresh_tick)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _clean_row:1617")
	if r.has("src"):
		out["src"] = String(r.src)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _clean_row:1619")
	return out


# ------------------------------------------------------------------ goods, the fence and the disguise

## The wares lifted with a stall's coin: one GOODS_ID good in the one inventory, marked stolen (src GOODS_SRC).
func lift_goods(slot: int, from_name: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd lift_goods:1627")
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd lift_goods:1628")
	if c == null or led == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd lift_goods:1630")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd lift_goods:1631")
	st["goods_seq"] = int(st["goods_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_law.gd lift_goods:1632")
	if led.add_goods(slot, GOODS_ID, 1, {"stolen": true, "src": GOODS_SRC}) <= 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd lift_goods:1634")
	var u := _unit(true)
	zzt = LoadTrace.zz(zzt, "valley_law.gd lift_goods:1635")
	u["stolen_from"] = from_name
	zzt = LoadTrace.zz(zzt, "valley_law.gd lift_goods:1636")
	u["stolen_tick"] = now_tick()
	zzt = LoadTrace.zz(zzt, "valley_law.gd lift_goods:1637")
	return u


## One good as the fence and the honest stall (UnderworldSim legal_merchant_goods / fence_goods) are offered it.
static func _unit(stolen: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"item_id": GOODS_ID, "name": GOODS_NAME, "base_value_cp": GOODS_VALUE_CP, "stolen": stolen,
		"notoriety": GOODS_NOTORIETY if stolen else 0.0, "laundered": false}


## The wares carried, one entry a good (honest ones first), read from the one inventory.
func pack_goods(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd pack_goods:1649")
	cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pack_goods:1650")
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pack_goods:1651")
	if led == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_law.gd pack_goods:1653")
	for r: Dictionary in led.goods_rows(slot):
		if String(r.get("id", "")) == GOODS_ID:
			for _i in int(r.get("count", 0)):
				out.append(_unit(bool(r.get("stolen", false))))
	zzt = LoadTrace.zz(zzt, "valley_law.gd pack_goods:1657")
	return out


## The ids under which the slot carries stolen goods other than a stall's wares: a townsman's belongings, and market
## goods out of somebody's chest (their stacks bear the mark; the honest cloth beside them is another stack).
static func _stolen_ids(led: ItemLedger, slot: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd _stolen_ids:1664")
	for r: Dictionary in led.goods_rows(slot):
		var id := String(r.get("id", ""))
		if bool(r.get("stolen", false)) and id != GOODS_ID and not out.has(id):
			out.append(id)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _stolen_ids:1668")
	return out


## Everything stolen in the pack that a fence knows a price for, one entry a thing: the stalls' wares first.
func stolen_goods(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = pack_goods(slot).filter(func(it: Dictionary) -> bool: return bool(it.get("stolen", false)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd stolen_goods:1674")
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stolen_goods:1675")
	if led != null:
		for id: String in _stolen_ids(led, slot):
			var k := ValleyThiefLife.kind_of(id)
			for _i in (led.goods_count(slot, id, "", 1) if not k.is_empty() else 0):
				out.append(_unit(true).merged({"item_id": id, "name": String(k.name), "base_value_cp": int(k.value)}, true))
	zzt = LoadTrace.zz(zzt, "valley_law.gd stolen_goods:1680")
	return out


## Something stolen goes in the pack, marked: `n` of goods `id`. Returns the count added.
func pocket(slot: int, id: String, n: int, unit_kg: float) -> int:
	var zzt := Time.get_ticks_usec()
	cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pocket:1686")
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd pocket:1687")
	return led.add_goods(slot, id, n, {"stolen": true, "src": GOODS_SRC, "unit_kg": unit_kg}) if led != null else 0


## An honest stall is offered the first goods in the pack: clean goods sell, stolen ones are refused (the stall reads
## the mark on the ledger's stack).
func offer_to_stall(slot: int, keeper_name: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var goods := pack_goods(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd offer_to_stall:1694")
	if goods.is_empty():
		return {"ok": false, "error": "nothing", "line": ScreenWords.w("valley.law.you_have_nothing_to_sell")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd offer_to_stall:1696")
	var it: Dictionary = goods[0]
	zzt = LoadTrace.zz(zzt, "valley_law.gd offer_to_stall:1697")
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd offer_to_stall:1698")
	var r := _uw_call(slot, func(uw: UnderworldSim) -> Dictionary: return uw.legal_merchant_goods(slot, it, "market_stall", now_tick()))
	zzt = LoadTrace.zz(zzt, "valley_law.gd offer_to_stall:1699")
	if bool(r.get("ok", false)) and led.take_goods(slot, GOODS_ID, 1, "", 0).is_empty():
		r = {"ok": false, "error": "item_not_owned"}   # cannot happen: the honest good was just read from the ledger
	zzt = LoadTrace.zz(zzt, "valley_law.gd offer_to_stall:1701")
	if String(r.get("error", "")) == "stolen_goods_rejected":
		r["line"] = ScreenWords.w("valley.law.turns_the_over_sees_whose_marks", {"keeper_name": keeper_name, "it": String(it.name)})
	elif bool(r.get("ok", false)):
		r["line"] = ScreenWords.w("valley.law.buys_the_for", {"keeper_name": keeper_name, "it": String(it.name), "payout_cp": VoiceWords.money(int(r.get("payout_cp", 0)))})
	else:
		r["line"] = ScreenWords.w("valley.law.will_not_buy_that", {"keeper_name": keeper_name})
	zzt = LoadTrace.zz(zzt, "valley_law.gd offer_to_stall:1707")
	return r


func heat() -> float:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_law.gd heat:1712")
	var c: Variant = s.get(&"hub_cc") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_law.gd heat:1713")
	return float(((c as CcSession).underworld.get_syndicate(SYNDICATE)).get("heat", 0.0)) if c != null else 0.0


func fence_quote(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_quote:1718")
	var total := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_quote:1719")
	if c == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_quote:1721")
	for it: Dictionary in stolen_goods(slot):
		var q: Dictionary = c.underworld.quote_fence_value(slot, SYNDICATE, int(it.base_value_cp), float(it.notoriety))
		total += int(q.get("buy_payout_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_quote:1724")
	return fence_pay(slot, total)   # cloud SK: roguery.fence_pay_mult


## The fence buys every stolen thing in the pack at his cut (UnderworldSim.fence_goods). Refused under lockdown.
func fence_sell(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var goods := stolen_goods(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_sell:1730")
	if goods.is_empty():
		return {"ok": false, "error": "nothing_stolen", "line": ScreenWords.w("valley.law.youve_nothing_i_want")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_sell:1732")
	var paid := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_sell:1733")
	var sold := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_sell:1734")
	var err := ""
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_sell:1735")
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_sell:1736")
	for it: Dictionary in goods:
		var taken: Array[Dictionary] = led.take_goods(slot, String(it.item_id), 1, "", 1)   # out of the ledger, back if he balks
		var r := _uw_call(slot, func(uw: UnderworldSim) -> Dictionary: return uw.fence_goods(slot, SYNDICATE, it, now_tick()))
		if not bool(r.get("ok", false)):
			led.put_goods_rows(slot, taken)
		if bool(r.get("ok", false)):
			paid += int(r.get("payout_cp", 0))
			sold += 1
		else:
			err = String(r.get("error", ""))
			break
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_sell:1747")
	if sold > 0:
		# cloud SK: roguery.fence_pay_mult: the fence's friend gets more than his cut (paid into the one purse).
		var extra := fence_pay(slot, paid) - paid
		if extra > 0:
			pay(slot, extra)
			paid += extra
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_sell:1753")
	if sold == 0:
		var why := ScreenWords.w("valley.law_life.too_many_eyes_on_us_this_week") if err == "fence_lockdown_high_heat" else ScreenWords.w("valley.law_life.not_tonight")
		return {"ok": false, "error": err, "line": why}
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_sell:1756")
	return {"ok": true, "sold": sold, "paid": paid,
		"line": ScreenWords.w("valley.law.he_weighs_the_goods_counts_out", {"money": VoiceWords.money(paid)})}


## Cloud WE: the fence buys one stolen thing that is no pack good (a horse), at his cut, with his heat and his lockdown.
## `thing`: UnderworldSim's goods record. {ok, paid, line}.
func fence_thing(slot: int, thing: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _uw_call(slot, func(uw: UnderworldSim) -> Dictionary: return uw.fence_goods(slot, SYNDICATE, thing, now_tick()))
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_thing:1764")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")),
			"line": ScreenWords.w("valley.law_life.too_many_eyes_on_us_this_week") if String(r.get("error", "")) == "fence_lockdown_high_heat" else ScreenWords.w("valley.law_life.not_tonight")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_thing:1767")
	var paid := int(r.get("payout_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_thing:1768")
	var extra := fence_pay(slot, paid) - paid
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_thing:1769")
	if extra > 0:
		pay(slot, extra)
	zzt = LoadTrace.zz(zzt, "valley_law.gd fence_thing:1771")
	return {"ok": true, "paid": paid + maxi(0, extra)}


## The fence takes one stolen good to have its marks taken off (UnderworldSim laundering: his fee from the purse,
## his cooldown). While he works it is his (the job holds it), not in the pack. Refused under lockdown or when broke.
func launder_start(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1778")
	var led := ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1779")
	if c == null or led == null or led.goods_count(slot, GOODS_ID, "", 1) <= 0:
		return {"ok": false, "error": "nothing_stolen"}
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1781")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1782")
	st["goods_seq"] = int(st["goods_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1783")
	var spec := _unit(true)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1784")
	spec["item_id"] = "%s_%d" % [GOODS_ID, int(st["goods_seq"])]
	# The purse is carried into the model first (as _uw_call does); nothing between here and the job may sweep the
	# old store, so the reconcile that follows waits until the good is in the job (or back in the ledger).
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1787")
	reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1788")
	var taken: Array[Dictionary] = led.take_goods(slot, GOODS_ID, 1, "", 1)
	# The model's laundering takes a good it holds: the good passes through items_by_slot into the job at once.
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1790")
	var reg: Dictionary = c.underworld.register_item(slot, spec)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1791")
	var r: Dictionary = {"ok": false, "error": String(reg.get("error", ""))}
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1792")
	if bool(reg.get("ok", false)):
		r = c.underworld.start_launder_item(slot, SYNDICATE, String(spec.item_id), now_tick())
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1794")
	if not bool(r.get("ok", false)):
		(c.underworld.items_by_slot.get(slot, {}) as Dictionary).erase(String(spec.item_id))
		led.put_goods_rows(slot, taken)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1797")
	reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_start:1798")
	return r


## What he asks to take the mark off the next stolen ware in the pack, and how long he needs: {fee, minutes}; {} with
## nothing to give him.
func launder_quote(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_quote:1805")
	var goods := stolen_goods(slot).filter(func(it: Dictionary) -> bool: return String(it.item_id) == GOODS_ID)   # (only a stall's wares have a mark to take off)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_quote:1806")
	if c == null or goods.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_quote:1808")
	var q: Dictionary = c.underworld.quote_fence_value(slot, SYNDICATE, int(goods[0].base_value_cp), float(goods[0].notoriety))
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_quote:1809")
	return {"fee": int(q["launder_fee_cp"]), "minutes": int(q["launder_cooldown_ticks"])} if bool(q.get("ok", false)) else {}


## The wares the fence is working on for the slot: {working, ready}.
func launder_jobs(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"working": 0, "ready": 0}
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_jobs:1815")
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_jobs:1816")
	for j: Dictionary in ((c.underworld.launder_jobs_by_slot.get(slot, {}) as Dictionary).values() if c != null else []):
		if String(j.get("syndicate_id", "")) == SYNDICATE:
			out["ready" if now_tick() >= int(j["ready_tick"]) else "working"] += 1
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_jobs:1819")
	return out


## Collects every good the fence has finished with: it comes back into the pack as honest wares (the mark is gone).
func launder_collect(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_collect:1825")
	if c == null:
		return {"ok": false, "error": "no_crime_models"}
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_collect:1827")
	var jobs: Array = (c.underworld.launder_jobs_by_slot.get(slot, {}) as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_collect:1828")
	jobs.sort()
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_collect:1829")
	var back := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_collect:1830")
	for iid: Variant in jobs:
		var r := _uw_call(slot, func(uw: UnderworldSim) -> Dictionary: return uw.collect_laundered_item(slot, SYNDICATE, String(iid), now_tick()))
		if bool(r.get("ok", false)):
			back += 1
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_collect:1834")
	_adopt_old_goods(slot, c)
	zzt = LoadTrace.zz(zzt, "valley_law.gd launder_collect:1835")
	return {"ok": back > 0, "back": back}


## Buys the fence's disguise (DisguiseSim garb: a hood and a plain townsman's coat) and puts it on. Refused when the
## purse cannot pay.
func buy_disguise(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd buy_disguise:1842")
	if bool(st["disguise_owned"]):
		return put_on_disguise(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd buy_disguise:1844")
	var have := purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd buy_disguise:1845")
	if have < DISGUISE_PRICE_CP:
		return {"ok": false, "error": "broke", "price": DISGUISE_PRICE_CP, "purse": have,
			"line": ScreenWords.w("valley.law.for_the_hood_and_coat_you_have", {"money": VoiceWords.money(DISGUISE_PRICE_CP), "have": int(have)})}
	zzt = LoadTrace.zz(zzt, "valley_law.gd buy_disguise:1848")
	pay(slot, -DISGUISE_PRICE_CP)
	zzt = LoadTrace.zz(zzt, "valley_law.gd buy_disguise:1849")
	st["disguise_owned"] = true
	zzt = LoadTrace.zz(zzt, "valley_law.gd buy_disguise:1850")
	var r := put_on_disguise(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd buy_disguise:1851")
	r["paid"] = DISGUISE_PRICE_CP
	zzt = LoadTrace.zz(zzt, "valley_law.gd buy_disguise:1852")
	r["line"] = ScreenWords.w("valley.law.you_pay_the_hood_comes_down", {"money": VoiceWords.money(DISGUISE_PRICE_CP)})
	zzt = LoadTrace.zz(zzt, "valley_law.gd buy_disguise:1853")
	return r


func put_on_disguise(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd put_on_disguise:1858")
	if c == null or not bool(_st(slot)["disguise_owned"]):
		return {"ok": false, "error": "no_disguise", "line": ScreenWords.w("valley.law.you_have_no_disguise")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd put_on_disguise:1860")
	var r: Dictionary = c.disguise.equip_disguise(slot, {"garb_faction": "townsfolk", "garb_role": "commoner",
		"hood_mask_cover": 0.8, "badge_kind": "none", "integrity": 1.0, "voice_accent_match": 0.9})
	zzt = LoadTrace.zz(zzt, "valley_law.gd put_on_disguise:1862")
	return {"ok": bool(r.get("ok", false)), "line": ScreenWords.w("valley.law.you_pull_the_hood_down_and")}


func take_off_disguise(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_off_disguise:1867")
	if c != null:
		c.disguise.clear_disguise(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_off_disguise:1869")
	return {"ok": true, "line": ScreenWords.w("valley.law.you_push_back_the_hood_anyone")}


# ------------------------------------------------------------------ the syndicate's job

func job(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_st(slot)["job"] as Dictionary).duplicate(true)


## The fence's syndicate offers one job a night: carry a parcel to the drop and come back for the pay. The reward
## rises with standing and is clamped to JOB_REWARD_MIN_CP..JOB_REWARD_MAX_CP; completing it raises the heat.
func take_job(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1882")
	if not (st["job"] as Dictionary).is_empty():
		return {"ok": false, "error": "busy", "line": ScreenWords.w("valley.law.youve_a_parcel_to_carry_already")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1884")
	if int(st["last_job_day"]) == today():
		return {"ok": false, "error": "cooldown", "line": ScreenWords.w("valley.law.nothing_more_tonight_come_back")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1886")
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1887")
	if c == null:
		return {"ok": false, "error": "no_models", "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1889")
	var rank := UnderworldSim.rank_of_standing(c.underworld.get_standing(slot, SYNDICATE))
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1890")
	var reward := job_reward(slot, rank)   # cloud SK: roguery.job_reward_add
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1891")
	var r: Dictionary = c.underworld.accept_contract(slot, SYNDICATE, ScreenWords.w("valley.law.carry_a_parcel_to_the_well"), reward, 8)
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1892")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "line": ScreenWords.w("valley.law_life.not_tonight")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1894")
	st["job"] = {"contract_id": int((r["contract"] as Dictionary)["contract_id"]), "stage": "carry", "reward": reward, "day": today()}
	zzt = LoadTrace.zz(zzt, "valley_law.gd take_job:1895")
	return {"ok": true, "reward": reward,
		"line": ScreenWords.w("valley.law.take_this_to_the_village_well", {"reward": int(reward)})}


func drop_parcel(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var j: Dictionary = _st(slot)["job"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd drop_parcel:1901")
	if String(j.get("stage", "")) != "carry":
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_law.gd drop_parcel:1903")
	j["stage"] = "delivered"
	zzt = LoadTrace.zz(zzt, "valley_law.gd drop_parcel:1904")
	return {"ok": true, "line": ScreenWords.w("valley.law.you_tuck_the_parcel_under_the")}


func collect_job(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd collect_job:1909")
	var j: Dictionary = st["job"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd collect_job:1910")
	if String(j.get("stage", "")) != "delivered":
		return {"ok": false, "line": ScreenWords.w("valley.law.the_parcel_first")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd collect_job:1912")
	var r := _uw_call(slot, func(uw: UnderworldSim) -> Dictionary: return uw.complete_contract(slot, int(j.contract_id)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd collect_job:1913")
	if not bool(r.get("ok", false)):
		return {"ok": false, "line": ScreenWords.w("valley.law.something_went_wrong")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd collect_job:1915")
	st["job"] = {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd collect_job:1916")
	st["last_job_day"] = today()
	zzt = LoadTrace.zz(zzt, "valley_law.gd collect_job:1917")
	return {"ok": true, "reward": int(j.reward), "line": ScreenWords.w("valley.law.he_counts_into_your_hand_good", {"money": VoiceWords.money(int(j.reward))})}


# ------------------------------------------------------------------ the court

## Who sits in judgement at the assize: the town's noble (Belorgard's store), with traits for TrialSim.
func magistrate() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd magistrate:1925")
	var ids: Array = s.persons.keys()
	zzt = LoadTrace.zz(zzt, "valley_law.gd magistrate:1926")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_law.gd magistrate:1927")
	var bench := towns.judge(here_sid()) if here_sid() != 0 else 0        # another town's court: whoever keeps its house
	zzt = LoadTrace.zz(zzt, "valley_law.gd magistrate:1928")
	if bench != 0:
		ids = [bench]
	zzt = LoadTrace.zz(zzt, "valley_law.gd magistrate:1930")
	for id: int in ids:
		if (id == bench or s.token(int(s.persons[id].role)) == &"role.noble" and not s.is_visitor(id)) and (int(s.persons[id].flags) & E.P_ALIVE):
			var t: Array = s.persons[id].traits
			return {"judge_id": id, "name": s.display_name(id), "culture_id": "hearthfolk",
				"honest": clampi(E.pole(t, &"honest"), -100, 100), "cruel": clampi(E.pole(t, &"cruel"), -100, 100),
				"greedy": clampi(E.pole(t, &"greedy"), -100, 100), "lawful": clampi(E.pole(t, &"loyal"), -100, 100)}
	zzt = LoadTrace.zz(zzt, "valley_law.gd magistrate:1936")
	return {"judge_id": 1, "name": ScreenWords.w("valley.law.the_magistrate"), "culture_id": "hearthfolk", "honest": 20, "cruel": 0, "greedy": 0, "lawful": 20}


## The witnesses to the slot's open charges as the town remembers them: everyone who holds the crime (hops 0 saw it,
## hops 1+ heard it), the player and whoever was paid or frightened into silence aside; at most 8, nearest the deed first.
func court_witnesses(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd court_witnesses:1943")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd court_witnesses:1944")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd court_witnesses:1945")
	for ch: Dictionary in charges_here(slot):
		var ev := int(ch.ev)
		if ev == 0 or not s.events.has(ev):
			continue
		var ids: Array = s.persons.keys()
		ids.sort()
		for id: int in ids:
			if s.is_player(id) or seen.has(id):
				continue
			var r: Dictionary = s.info_row(id, ev)
			if r.is_empty() or (not planted_court_deaf and PeopleSim.keeps_quiet(s, id, ev)):
				continue
			seen[id] = true
			rows.append({"witness_id": id, "name": s.display_name(id), "hops": int(r.hops), "confidence": clampi(int(r.confidence), 0, 255),
				"distortion": clampi(int(r.distortion), 0, 255), "credibility": 1.0})
	zzt = LoadTrace.zz(zzt, "valley_law.gd court_witnesses:1960")
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.hops) < int(b.hops) or (int(a.hops) == int(b.hops) and int(a.witness_id) < int(b.witness_id)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd court_witnesses:1962")
	return rows.slice(0, 8)


## Tests only (test_life_silence, the planted fault): true lets the court hear those who were silenced.
static var planted_court_deaf := false


## How many who know of an open charge keep quiet about all they could say (the assize card).
func silent_witnesses(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd silent_witnesses:1972")
	var speaks := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd silent_witnesses:1973")
	var quiet := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd silent_witnesses:1974")
	for ch: Dictionary in charges_here(slot):
		for id: int in (s.persons.keys() if s.events.has(int(ch.ev)) else []):
			if s.is_player(id) or (s.info_row(id, int(ch.ev)) as Dictionary).is_empty():
				continue
			var side := quiet if PeopleSim.keeps_quiet(s, id, int(ch.ev)) else speaks
			side[id] = true
	zzt = LoadTrace.zz(zzt, "valley_law.gd silent_witnesses:1980")
	return quiet.keys().filter(func(id: int) -> bool: return not speaks.has(id)).size()


# ------------------------------------------------------------------ silencing a witness (law.md; DialogueService._silence)

const SILENCE_MAX_CP := 600
const SILENCE_MAX_EVENTS := 8


## The coin one asks to forget one crime: its fine, more from the honest (it weighs on them) and the greedy (they know
## its worth), half from one who only heard of it; a victim wants what was taken back besides.
static func silence_price(fine: int, honest: int, greedy: int, hops: int, taken: int) -> int:
	var zzt := Time.get_ticks_usec()
	var p := fine * (200 + clampi(honest, 0, 100) + clampi(greedy, 0, 100)) / 200
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_price:1993")
	return maxi(FINE_MIN_CP, p if hops == 0 else p / 2) + taken


## Crime `ev` is dealt with: answered, or its charge is closed (paid, judged, worn off).
func settled(slot: int, ev: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if is_answered(slot, ev):
		return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd settled:2000")
	return ev in (_st(slot)["crimes"] as Dictionary).values() and not open_charges(slot).any(func(ch: Dictionary) -> bool: return int(ch.ev) == ev)


## Whether the player can know that `npc` could speak of `ev`: they were named ("Tessa saw you": the first witness, or
## the one it was done to), or have said so to the player's face (the deed line of a talk).
func knows_of_witness(slot: int, npc: int, ev: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd knows_of_witness:2007")
	if bool(d.dialogue.memory(int(d.call(&"person_of", slot))).was_told(npc, ev)):
		return true
	zzt = LoadTrace.zz(zzt, "valley_law.gd knows_of_witness:2009")
	for rec: Dictionary in (d.get(&"log") as Array):
		if int(rec.get("event", 0)) == ev and int(rec.get("slot", -1)) == slot:
			var w: Array = rec.get("witnesses", [])
			return int(rec.get("victim", 0)) == npc or (not w.is_empty() and int(w[0]) == npc)
	zzt = LoadTrace.zz(zzt, "valley_law.gd knows_of_witness:2013")
	return false


## What `npc` could tell of the slot's crimes and the player knows they could: DialogueService.stake_fn's shape, the
## gravest crime first. Coin can also replace fear; a crime already paid for, answered or closed is not offered.
func silence_stake(slot: int, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2020")
	var d := deeds()
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2021")
	var pid := int(d.call(&"person_of", slot)) if d != null else 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2022")
	if s == null or pid == 0 or not s.persons.has(npc):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2024")
	var p: Dictionary = s.persons[npc]
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2025")
	var sex := clampi(int(p.sex), 0, 2)
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2026")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2027")
	for r: Dictionary in s.info_of(npc):
		var ev := int(r.event)
		var e: Dictionary = s.events.get(ev, {})
		if not PeopleSim._is_crime_event(e, s) or PeopleSim._actor(e, E.R_AGENT) != pid or Judge.took_bribe(s, npc, e):
			continue
		var until := int(s.silenced.get("%d:%d" % [npc, ev], -1))
		if until == 0 or settled(slot, ev) or not knows_of_witness(slot, npc, ev):
			continue
		var victim := PeopleSim._actor(e, E.R_VICTIM) == npc
		var sub := String(s.token(int(e.subkind)))
		var taken := int((e.payload as Array)[0]) + (GOODS_VALUE_CP if sub == "stall" else 0) if victim else 0
		var fine := fine_for(ev)
		rows.append({"ev": ev, "fine": fine, "victim": victim, "afraid": until > int(s.tick),
			"price": silence_price(fine, E.pole(p.traits, &"honest"), E.pole(p.traits, &"greedy"), int(r.hops), taken),
			"what": known_words(String(E.DEED_KINDS[int(e.deed_kind)]), sub, "victim" if victim else ("saw" if int(r.hops) == 0 else "heard"), sex)})
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2042")
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.fine) > int(b.fine) or (int(a.fine) == int(b.fine) and int(a.ev) < int(b.ev)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2043")
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2044")
	var them := String(["her", "him", "them"][sex])
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2045")
	for verb: String in ["bribe", "threaten"]:
		var mine := rows.filter(func(q: Dictionary) -> bool: return verb == "bribe" or not bool(q.afraid)).slice(0, SILENCE_MAX_EVENTS)
		if mine.is_empty():
			continue
		var words: Array = []
		var price := 0
		for q: Dictionary in mine:
			price += int(q.price)
			if not (q.what in words):
				words.append(q.what)
		price = mini(price, SILENCE_MAX_CP)
		var what := (String(words[0]) if words.size() == 1 else ScreenWords.w("valley.law.this_and_that", {"first": words[0], "second": words[1]})) + (ScreenWords.w("valley.law.and_the_rest") if words.size() > 2 else "")
		out[verb] = {"events": mine.map(func(q: Dictionary) -> int: return int(q.ev)), "price": price, "what": what,
			"grave": int(mine[0].fine) >= ARSON_CP, "victim": mine.any(func(q: Dictionary) -> bool: return bool(q.victim)),
			"label": ScreenWords.w("valley.law.pay_to_forget", {"them": them, "what": what, "money": VoiceWords.money(price)}) if verb == "bribe" else ScreenWords.w("valley.law.make_afraid_to_speak_of", {"them": them, "what": what})}
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_stake:2060")
	return out


## What somebody knows of a crime, as the player would say it: `how` saw, heard or victim; `sex` 0 she, 1 he, 2 they.
## A kind with no words of its own is "the <its word on the sheet>".
static func known_words(kind: String, sub: String, how: String, sex: int) -> String:
	var zzt := Time.get_ticks_usec()
	var where := "stall" if kind == "Theft" and sub == "stall" else ("granary" if kind == "Arson" and sub == "granary" else "")
	zzt = LoadTrace.zz(zzt, "valley_law.gd known_words:2067")
	if where != "" and how != "victim":
		var who := {"who": ["she", "he", "they"][sex]}
		if where == "stall":
			return ScreenWords.w("valley.law.what_they_saw_at_the_stall", who) if how == "saw" else ScreenWords.w("valley.law.what_they_heard_about_the_stall", who)
		return ScreenWords.w("valley.law.what_they_saw_at_the_granary", who) if how == "saw" else ScreenWords.w("valley.law.what_they_heard_about_the_granary", who)
	zzt = LoadTrace.zz(zzt, "valley_law.gd known_words:2072")
	match kind:
		"Theft", "Pickpocket":
			if how != "victim":
				return ScreenWords.w("valley.law.the_theft")
			return ScreenWords.w("valley.law.what_you_took_from", {"whom": ["her", "him", "them"][sex]}) if where == "" \
				else ScreenWords.w("valley.law.what_you_took_from_stall", {"whose": ["her", "his", "their"][sex]})
		"Arson":
			return ScreenWords.w("valley.law.the_fire_at_the_granary") if where != "" else ScreenWords.w("valley.law.the_fire")
		"Threaten":
			return ScreenWords.w("valley.law.your_threats")
		"Bribe":
			return ScreenWords.w("valley.law.the_bribe_you_offered")
		"Vandalism":
			return ScreenWords.w("valley.law.the_damage_you_did")
		"Assault", "Wound":
			return ScreenWords.w("valley.law.the_blow_you_struck")
		"LockPicked":
			return ScreenWords.w("valley.law.the_lock_you_picked")
	zzt = LoadTrace.zz(zzt, "valley_law.gd known_words:2090")
	return ScreenWords.w("valley.law.the_crime", {"crime": _crime_word(kind, sub)})


## What the player is told once a witness was asked for silence (`rec`: the Bribe or Threaten, ValleyDeeds): who keeps
## quiet about what, who saw it done, what it leaves on the sheet. Written in the journal too.
func silence_told(slot: int, rec: Dictionary, stake: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_told:2097")
	var nm := String(s.first_name(int(rec.victim)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_told:2098")
	var paid := String(rec.kind) == "Bribe"
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_told:2099")
	var wit: Array = rec.witnesses
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_told:2100")
	var line := ""
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_told:2101")
	var title := ScreenWords.w("valley.law.paid_for_silence") if paid else ScreenWords.w("valley.law.frightened_into_silence")
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_told:2102")
	if String(rec.subkind) == "refused":
		title = ScreenWords.w("valley.law.would_not_be_silenced")
		var told := {"name": nm, "money": VoiceWords.money(bounty(slot))}
		line = ScreenWords.w("valley.law.tells_the_watch_of_a_bribe", told) if paid else ScreenWords.w("valley.law.tells_the_watch_of_threats", told)
	else:
		var told := {"name": nm, "what": String(stake.what)}
		line = ScreenWords.w("valley.law.will_say_nothing_of", told) if paid else ScreenWords.w("valley.law.is_afraid_and_will_say_nothing", told)
		if open_charges(slot).any(func(ch: Dictionary) -> bool: return int(ch.ev) in (stake.events as Array)):
			line += ScreenWords.w("valley.law.the_charge_stands_with_one")
		if not wit.is_empty():
			var seen := {"name": String(s.first_name(int(wit[0])))}
			line += ScreenWords.w("valley.law.but_saw_you_pay", seen) if paid else ScreenWords.w("valley.law.but_saw_you_at_it", seen)
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_told:2114")
	_journal(slot, title, line)
	zzt = LoadTrace.zz(zzt, "valley_law.gd silence_told:2115")
	return line


## The bench's own part of a trial: begun, pleaded, decided. {ok, docket} or {ok: false, error, line}.
func _try(c: CcSession, slot: int, guilty: bool, wit: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b: Dictionary = c.trials.begin_trial(slot, JURISDICTION, magistrate(), wit, [], "surrender", now_tick())
	zzt = LoadTrace.zz(zzt, "valley_law.gd _try:2121")
	if not bool(b.get("ok", false)):
		return {"ok": false, "error": String(b.get("error", "")), "line": ScreenWords.w("valley.law.the_court_will_not_hear_you")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd _try:2123")
	if guilty:
		c.trials.submit_defense(slot, "plead_guilty", {})
	zzt = LoadTrace.zz(zzt, "valley_law.gd _try:2125")
	var r: Dictionary = c.trials.resolve_trial(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _try:2126")
	return {"ok": true, "docket": r.docket} if bool(r.get("ok", false)) else {"ok": false, "error": String(r.get("error", ""))}


## The slot gives itself up to the assize and pleads (`guilty` true: TrialSim plead_guilty; false: not guilty).
## The verdict is applied: acquitted or fined (from the purse, at most BOUNTY_CAP_CP) closes the charges and their
## warrants; the stocks and gaol are a sentence in the cell (start_sentence); exile leaves the bounty standing.
func stand_trial(slot: int, guilty: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2134")
	if c == null:
		return {"ok": false, "error": "no_models"}
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2136")
	sync_warrant(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2137")
	charge_known(slot)                          # the court hears every charge the town can put to you
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2138")
	var charges := charges_here(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2139")
	if charges.is_empty():
		return {"ok": false, "error": "no_active_charges", "line": ScreenWords.w("valley.law.the_clerk_finds_no_charge")}
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2141")
	if serving(slot):
		return {"ok": false, "error": "serving"}
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2143")
	c.disguise.clear_disguise(slot)             # you give your name and show your face
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2144")
	var wit := court_witnesses(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2145")
	var before := reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2146")
	var cap := cap_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2147")
	var fires := mini(_grave_cp(charges), GRANARY_MAX_CP)
	# What another realm holds against him is not before this bench: set aside while it sits, and it stands after.
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2149")
	var mine := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2150")
	for ch0: Dictionary in charges:
		mine[int(ch0.crime_id)] = true
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2152")
	var aside: Array = (c.trials.crimes_by_slot.get(slot, []) as Array).filter(func(cr0: Dictionary) -> bool:
		return not bool(cr0.get("resolved", false)) and String(cr0.get("faction_id", "")) == JURISDICTION and not mine.has(int(cr0.crime_id)))
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2154")
	for cr1: Dictionary in aside:
		cr1["faction_id"] = JURISDICTION + "_elsewhere"
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2156")
	var tried := _try(c, slot, guilty, wit)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2157")
	for cr2: Dictionary in aside:
		cr2["faction_id"] = JURISDICTION
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2159")
	if not bool(tried.get("ok", false)):
		return tried
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2161")
	var dk: Dictionary = tried.docket
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2162")
	var verdict := String(dk.verdict)
	# TrialSim took the fine from its coin, which the purse mirrors; never more than the cap.
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2164")
	var fine := before - reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2165")
	if fine > cap:
		pay(slot, fine - cap)
		fine = cap
	# Bread is owed in full whatever the plea earns: the stocks halve a fine for theft, not for a burnt granary. What
	# the purse cannot pay is not asked twice.
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2170")
	if verdict in ["fined", "stocks_pillory", "gaol_sentence"]:
		fine += int(hold_back_bread(slot, fires - fine, _burnt(charges)).paid)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2172")
	fine = maxi(0, fine)
	# The court answered these crimes: the watch's warrants for them close (every guard counts them dealt with).
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2174")
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2175")
	var closed := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2176")
	if verdict != "exiled_outlaw":
		for ch: Dictionary in charges:
			if int(ch.ev) != 0:
				PeopleSim._close_warrant(s, int(ch.ev))
				closed += 1
	else:
		c.trials.bounty_by_slot[slot] = mini(int(c.trials.bounty_by_slot.get(slot, 0)), cap)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2183")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2184")
	st["trials"] = int(st["trials"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2185")
	var sent := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2186")
	match verdict:
		"stocks_pillory":
			sent = start_sentence(slot, STOCKS_H, ScreenWords.w("valley.law.set_in_the_stocks_by_the_assize"))
		"gaol_sentence":
			sent = start_sentence(slot, clampi(int(dk.get("gaol_days", 1)) * 4, SENTENCE_MIN_H, SENTENCE_MAX_H), ScreenWords.w("valley.law.sentenced_by_the_assize"))
		"fined", "acquitted":
			if owed_hours(slot) > 0:                    # cloud SK magic: the court sends him back for the rest
				sent = start_sentence(slot, 0, ScreenWords.w("valley.law.sent_back_by_the_assize"))
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2194")
	var sc: Dictionary = dk.get("scores", {})
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2195")
	var what := charge_words(slot, charges)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2196")
	var line := ""
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2197")
	if guilty:
		# A guilty plea is a confession: the court does not need its witnesses (QA PLAY_2 chaos finding 4).
		line = ScreenWords.w("valley.law.you_confess_to_before_verdict", {"what": what, "dk": String(dk.judge_name), "verdict_words": verdict_words(verdict)})
	else:
		line = ScreenWords.w("valley.law.hears_and_who_heard_it_said_of", {"dk": String(dk.judge_name), "direct_eyewitnesses": VoiceWords.count(int(sc.get("direct_eyewitnesses", 0)), "eyewitness", "eyewitnesses"), "hearsay_witnesses": int(sc.get("hearsay_witnesses", 0)), "what": what, "verdict_words": verdict_words(verdict)})
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2202")
	if fine > 0:
		line += ScreenWords.w("valley.law.you_pay", {"money": VoiceWords.money(fine)})
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2204")
	_journal(slot, ScreenWords.w("valley.law.before_the_assize"), line)
	zzt = LoadTrace.zz(zzt, "valley_law.gd stand_trial:2205")
	return {"ok": true, "verdict": verdict, "docket": dk, "fine": fine, "charges": charges, "purse_before": before, "warrants_closed": closed,
		"sentence": sent, "witnesses": wit.size(), "line": line}


static func verdict_words(v: String) -> String:
	var zzt := Time.get_ticks_usec()
	match v:
		"acquitted":
			return ScreenWords.w("valley.law.not_guilty_you_go_free")
		"fined":
			return ScreenWords.w("valley.law.guilty_a_fine")
		"stocks_pillory":
			return ScreenWords.w("valley.law.guilty_a_fine_and_two_hours_in")
		"gaol_sentence":
			return ScreenWords.w("valley.law.guilty_time_in_the_cells")
		"exiled_outlaw":
			return ScreenWords.w("valley.law.outlawed_the_bounty_stands")
	zzt = LoadTrace.zz(zzt, "valley_law.gd verdict_words:2221")
	return v


# ------------------------------------------------------------------ the town's people under a sentence (docs/cloud/x/night.md)

## The one record of the law carries a townsman's sentence as it carries the player's: who, to what, from when until
## when, who judged. ValleyCourt's bench and the watch write it here; the bench's `stocks` and `gaol` are read from it
## (ValleyCourt.town), and so whatever keeps the body there and speaks at the empty post (the people lane's court day).
## Shared by all players of the session (the town's), saved with the court (CRIM, valley_court "sentences").
const HELD := "held"            # in the lock-up until the bench sits: no sentence yet
const STOCKS := "stocks"
const GAOL := "gaol"
const KINDS := [HELD, STOCKS, GAOL]


func _people() -> Array:
	var zzt := Time.get_ticks_usec()
	return ValleyCourt.state_of(session).get_or_add("sentences", []) as Array


## Sentences the townsman `person` (an id of Belorgard's store) to `what` (HELD, STOCKS, GAOL) for `minutes` from now.
## `opts`: judge (Person id, 0 none), judge_slot (the player slot that judged, -1 none), charge (words), from (tick).
## A new sentence replaces one still running. Returns the record.
func sentence_person(person: int, what: String, minutes: int, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_person:2245")
	if s == null or not s.persons.has(person) or not (what in KINDS) or minutes <= 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_person:2247")
	var rows := _people()
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_person:2248")
	for i in range(rows.size() - 1, -1, -1):
		if int(rows[i].person) == person or int(rows[i].until) <= now_tick():      # (and whose time has run)
			rows.remove_at(i)
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_person:2251")
	var judge := int(opts.get("judge", 0))
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_person:2252")
	var from := int(opts.get("from", now_tick()))
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_person:2253")
	var rec := {"person": person, "key": String((s.extra.get(person, {}) as Dictionary).get("key", "")), "name": String(s.display_name(person)),
		"what": what, "charge": String(opts.get("charge", "")), "from": from, "until": from + minutes, "judge": judge,
		"judge_name": String(s.display_name(judge)) if judge != 0 and s.persons.has(judge) else "", "judge_slot": int(opts.get("judge_slot", -1)),
		"sid": int(session.get(&"active_settlement_id"))}
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_person:2257")
	rows.append(rec)
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_person:2258")
	return rec.duplicate()


## Everybody whose sentence runs now, the oldest first: [{person, key, name, what, charge, from, until (ticks), judge,
## judge_name, judge_slot, sid}]. `sid` 0: every town.
func sentenced(sid: int = 0) -> Array:
	var zzt := Time.get_ticks_usec()
	var now := now_tick()
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentenced:2265")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentenced:2266")
	for r: Dictionary in _people():
		if int(r.until) > now and (sid == 0 or int(r.sid) == sid):
			out.append(r.duplicate())
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentenced:2269")
	return out


## The sentence of `person` that runs now, {} when they are free.
func sentence_of(person: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in sentenced():
		if int(r.person) == person:
			return r
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_of:2277")
	return {}


## The same by a resident's key (ValleyResidents.Agent.key).
func sentence_of_key(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in sentenced():
		if key != "" and String(r.key) == key:
			return r
	zzt = LoadTrace.zz(zzt, "valley_law.gd sentence_of_key:2285")
	return {}


## Ends the sentence of `person` before its time (let out, pardoned). Returns the record, {} when there was none.
func end_sentence_of(person: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rows := _people()
	zzt = LoadTrace.zz(zzt, "valley_law.gd end_sentence_of:2291")
	for i in rows.size():
		if int(rows[i].person) == person:
			var r: Dictionary = rows[i]
			rows.remove_at(i)
			return r
	zzt = LoadTrace.zz(zzt, "valley_law.gd end_sentence_of:2296")
	return {}


# ------------------------------------------------------------------ the loop back to the mean

## Once a day (any call on a new day catches up): every open crime's bounty wears off by BOUNTY_DECAY_CP a day and
## a crime at 0 is let go (its warrant closes); the syndicate's heat falls back toward where it started.
func decay(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2305")
	var d := today()
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2306")
	if int(st["decay_day"]) < 0:
		st["decay_day"] = d
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2309")
	var days := d - int(st["decay_day"])
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2310")
	if days <= 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2312")
	st["decay_day"] = d
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2313")
	var c := cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2314")
	if c == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2316")
	var let_go: Array[int] = c.trials.decay_bounties(slot, BOUNTY_DECAY_CP * days)
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2317")
	var cr: Dictionary = st["crimes"]
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2318")
	var s: Object = store()
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2319")
	var closed := 0
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2320")
	for cid: int in let_go:
		var ev := int(cr.get(str(cid), 0))
		if ev != 0 and s != null:
			PeopleSim._close_warrant(s, ev)
			closed += 1
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2325")
	for sid: String in HEAT_FLOOR.keys():
		var syn: Dictionary = c.underworld.get_syndicate(sid)
		if not syn.is_empty():
			c.underworld.set_syndicate_heat(sid, maxf(float(HEAT_FLOOR[sid]), float(syn.heat) - HEAT_DECAY * days))
	zzt = LoadTrace.zz(zzt, "valley_law.gd decay:2329")
	return {"days": days, "let_go": let_go.size(), "warrants_closed": closed}


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PLYR"  # l10n: ok (a tag of the save file)


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or not _slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2353")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2354")
	var cr := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2355")
	var keys: Array = (st["crimes"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2356")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2357")
	for k: Variant in keys:
		cr[String(k)] = int(st["crimes"][k])
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2359")
	var out := {"schema_version": SCHEMA_VERSION, "sentence": (st["sentence"] as Dictionary).duplicate(true),
		"disguise_owned": bool(st["disguise_owned"]), "crimes": cr,
		"goods_seq": int(st["goods_seq"]), "job": (st["job"] as Dictionary).duplicate(true),
		"last_job_day": int(st["last_job_day"]), "decay_day": int(st["decay_day"]), "served_h": int(st["served_h"]),
		"unnamed": int(st["unnamed"]), "trials": int(st["trials"]), "answered": (st["answered"] as Array).duplicate()}
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2364")
	if st.has("thief"):
		out["thief"] = (st["thief"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2366")
	if not (st["owed"] as Dictionary).is_empty():
		out["owed"] = (st["owed"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2368")
	if int(st.get("word_until", 0)) != 0:
		out["word_until"] = int(st["word_until"])      # cloud SK act: only when given
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2370")
	if st.has("atoned_day"):
		out["atoned_day"] = int(st["atoned_day"])
	zzt = LoadTrace.zz(zzt, "valley_law.gd to_dict:2372")
	return out


## The watch's hold in a saved sentence: goods rows (`held_goods`), or a pre-cloud-W save's `held_items` converted once.
static func _load_held(sn: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_held:2378")
	if sn.get("held_goods") is Array:
		for r_v: Variant in (sn.held_goods as Array):
			var r := _clean_row(r_v as Dictionary) if r_v is Dictionary else {}
			if not r.is_empty():
				rows.append(r)
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_held:2383")
	if sn.get("held_items") is Array:
		rows.append_array(_held_rows_of_items(sn.held_items as Array))
	zzt = LoadTrace.zz(zzt, "valley_law.gd _load_held:2385")
	return rows


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot is int):
		return {"ok": false, "error": "PLYR.valley_law needs a slot"}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2391")
	var s := int(slot)
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2392")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].valley_law is not a Dictionary" % s}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2394")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2395")
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2398")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("crimes") is Dictionary) or not (dd.get("sentence") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].valley_law: bad schema" % s}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2400")
	var cr := {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2401")
	for k: Variant in (dd["crimes"] as Dictionary).keys():
		cr[String(k)] = int((dd["crimes"] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2403")
	var sn: Dictionary = (dd["sentence"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2404")
	if not sn.is_empty():
		var hi := {}
		for g: Variant in (sn.get("held_inv", {}) as Dictionary).keys():
			hi[String(g)] = int(sn.held_inv[g])
		sn = {"start_tick": int(sn.get("start_tick", 0)), "release_tick": int(sn.get("release_tick", 0)),
			"hours": int(sn.get("hours", 0)), "reason": String(sn.get("reason", "")), "cause": int(sn.get("cause", 0)), "sid": int(sn.get("sid", 0)),
			"held_inv": hi, "held_goods": _load_held(sn), "bars": int(sn.get("bars", 0)), "watched": int(sn.get("watched", 0))}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2411")
	var owed: Dictionary = (dd["owed"] as Dictionary).duplicate(true) if dd.get("owed") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2412")
	if not owed.is_empty():
		var oi := {}
		for g: Variant in (owed.get("held_inv", {}) as Dictionary).keys():
			oi[String(g)] = int(owed.held_inv[g])
		owed = {"minutes": maxi(0, int(owed.get("minutes", 0))), "held_inv": oi, "held_goods": _load_held(owed)}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2417")
	var jb: Dictionary = (dd.get("job", {}) as Dictionary).duplicate(true) if dd.get("job") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2418")
	if not jb.is_empty():
		jb = {"contract_id": int(jb.get("contract_id", 0)), "stage": String(jb.get("stage", "")), "reward": int(jb.get("reward", 0)),
			"day": int(jb.get("day", 0))}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2421")
	var answered: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2422")
	for a: Variant in (dd.get("answered", []) as Array if dd.get("answered", []) is Array else []):
		answered.append(int(a))
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2424")
	_slots[s] = {"sentence": sn, "disguise_owned": bool(dd.get("disguise_owned", false)), "crimes": cr, "goods_seq": int(dd.get("goods_seq", 0)), "job": jb, "last_job_day": int(dd.get("last_job_day", -1)),
		"decay_day": int(dd.get("decay_day", -1)), "served_h": int(dd.get("served_h", 0)), "unnamed": int(dd.get("unnamed", 0)),
		"trials": int(dd.get("trials", 0)), "answered": answered, "owed": owed}
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2427")
	var th := _load_thief(dd.get("thief"))      # optional: a save from before the walked town's purses has none
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2428")
	if not th.is_empty():
		_slots[s]["thief"] = th
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2430")
	if int(dd.get("word_until", 0)) > 0:
		_slots[s]["word_until"] = int(dd["word_until"])
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2432")
	if dd.has("atoned_day"):      # optional: no penance yet
		_slots[s]["atoned_day"] = int(dd["atoned_day"])
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2434")
	_blaze.erase(s)
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2435")
	_known_sig.erase(s)
	zzt = LoadTrace.zz(zzt, "valley_law.gd from_dict:2436")
	return {"ok": true, "error": ""}
