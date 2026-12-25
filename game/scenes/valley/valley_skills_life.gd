class_name ValleySkillsLife
extends RefCounted
## B2 (cloud X skills): use-based weapon skills and trades lived in the walked valley. A ValleyLife provider
## ("skills"); per LivingValley, for its own player slot (lv.local_slot) only. No singletons, no RNG.
##
##  (a) Felt in play: every APPLY_EVERY_S the weapon in hand is looked up (the same weapon id -> family rule as the
##      hit hook, ValleyEconomyBinding.record_use) and WeaponSkills.felt_combat_mods (bounded by its FELT_CAPS) is
##      put on the player's own body: RigActor.skill_mods (swing stamina, reach, poise break, armour pierce, read
##      by RigActor and DungeonFight) and ActionFSM.draw_speed_mult (bow draw; 1.0 for every other family).
##  (b) The world answers: a family's level rising or a perk opening is a HUD toast ("Your blade work is sharper:
##      Flowing Edge"). Toasts queue, coalesce per family (the newest level wins), wait TOAST_HOLD_S after the event
##      (so the game's own line is read first) and keep TOAST_GAP_S apart. A load swaps the model: the snapshot is
##      retaken silently, so restored levels never toast.
##  (c) Trades: a shift at the smithy's forge (ValleySurfaces day_labour, workplace smithy, the forge's existing
##      E) teaches smithing ("craft", ItemLedger knowledge; TradeSkills) and pays a skilled hand a bonus.
##  (d) The drill-master at the drill ring: paid lessons (ValleySkillLessons: price per level, one a day,
##      an hour of the clock each, level cap).
##  (e) The day's bounds (AUDIT_1 item 4): a shift, a grooming or a lesson taken owes the clock its minutes; paid here, each
##      frame, through the living clock. The bound itself is ValleySkillLessons'; the router and the stables ask it.
##  (f) The timber post that teaches nothing (past its level) says so once a family: R8 of AUDIT_1 round 2.

const PROVIDER := "skills"
const TRAINER_ID := "skills:drill_master"
const TRAINER_REACH_M := 2.2
const TRAINER_OFFSET_M := 3.6
const APPLY_EVERY_S := 0.25
const TOAST_GAP_S := 4.0
const TOAST_HOLD_S := 2.0
const TOAST_QUEUE_MAX := 4
const TOAST_LOG_MAX := 24

## How the world names a family's practice in a toast.
const FAMILY_WORK := {
	"blade": "blade work",
	"short": "short-blade work",
	"heavy": "heavy-weapon work",
	"polearm": "polearm work",
	"ranged": "marksmanship",
	"unarmed": "brawling",
}
const FAMILY_NAME := {
	"blade": "Blades",
	"short": "Short blades",
	"heavy": "Heavy weapons",
	"polearm": "Polearms",
	"ranged": "Bows and throwing",
	"unarmed": "Unarmed",
}

var toast_log: Array[String] = []       # the lines shown, newest last (tests and tools read it)
var last_mods: Dictionary = {}          # what was last put on the body
var last_shift: Dictionary = {}         # the last forge shift's trade outcome
var last_lesson: Dictionary = {}        # the last lesson's outcome (ok or refused)

var _lv: Node = null
var _acc := 0.0
var _clock := 0.0
var _since_toast := 999.0
var _ws_seen: WeaponSkills = null
var _slot_seen := -1
var _levels: Dictionary = {}            # family -> level
var _perks: Dictionary = {}             # family -> Array of perk ids
var _queue: Array[Dictionary] = []      # {fam, kind: level|perk|trade, text, at}
var _surf_bound: Object = null
var _card: InteractionCardPresenter = null


# ------------------------------------------------------------------ readers

static func _session(lv: Node) -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q74(lv)
	ValleyLife.QE("valley_skills_life._session", _qt)
	return _qr


static func _session_q74(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _ws(lv: Node) -> WeaponSkills:
	var _qt := ValleyLife.QB()
	var _qr: WeaponSkills = _ws_q74(lv)
	ValleyLife.QE("valley_skills_life._ws", _qt)
	return _qr


static func _ws_q74(lv: Node) -> WeaponSkills:
	var s := _session(lv)
	return s.progression.weapon_skills if s != null and s.progression != null else null


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q74(lv)
	ValleyLife.QE("valley_skills_life._slot", _qt)
	return _qr


static func _slot_q74(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


## The skill key for the weapon in hand (the hit hook's own rule): its id when WeaponSkills knows it, else the
## fallback table's family; "" with no weapon a family knows (a staff).
static func weapon_key(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = weapon_key_q74(lv)
	ValleyLife.QE("valley_skills_life.weapon_key", _qt)
	return _qr


static func weapon_key_q74(lv: Node) -> String:
	var ws := _ws(lv)
	var lo: Variant = lv.get(&"weapon_loadout") if lv != null else null
	if ws == null or not (lo is WeaponLoadoutController):
		return ""
	var wid := String((lo as WeaponLoadoutController).get_active_loadout().get("weapon_id", ""))
	if ws.resolve_skill_family(wid) != "":
		return wid
	var fb: Dictionary = WeaponLoadoutController.FALLBACK_WEAPONS.get(wid, {})
	var fam := String(fb.get("family", ""))
	return fam if ws.resolve_skill_family(fam) != "" else ""


func trainer_pos(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = trainer_pos_q74(lv)
	ValleyLife.QE("valley_skills_life.trainer_pos", _qt)
	return _qr


func trainer_pos_q74(lv: Node) -> Vector3:
	var ring: Variant = ValleyGroundedProps.use_point_of(lv, "sparring_ring")
	if not (ring is Vector3):
		return Vector3.INF
	var rp: Vector3 = ring
	var w := lv.get(&"world") as ValleyWorld
	var toward := Vector3(-1.0, 0.0, 0.0)
	if w != null and w.smithy_pos != Vector3.ZERO:
		var d := Vector3(w.smithy_pos.x - rp.x, 0.0, w.smithy_pos.z - rp.z)
		if d.length() > 0.5:
			toward = d.normalized()
	var at := rp + toward * TRAINER_OFFSET_M
	if w != null and w.landscape != null:
		at.y = float(w.landscape.ground_y_at(at.x, at.z))
	return at


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q74(lv, pos, _fwd)
	ValleyLife.QE("valley_skills_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q74(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var at := trainer_pos(lv)
	if not at.is_finite() or Vector2(at.x - pos.x, at.z - pos.z).length() > 8.0:
		return []
	return [{"id": TRAINER_ID, "pos": Vector3(at.x, pos.y, at.z), "reach": TRAINER_REACH_M, "fixed": true}]


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q74(lv, t)
	ValleyLife.QE("valley_skills_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q74(lv: Node, t: Dictionary) -> String:
	if String(t.get("id", "")) == TRAINER_ID:
		var txt := "[@interact] Ask the drill-master for a lesson"
		var bl := ValleySkillLessons.of(_session(lv))
		var chk: Dictionary = bl.bound_check(_slot(lv), "lesson") if bl != null else {"ok": true}
		return txt if bool(chk["ok"]) else "%s: taken today, again after dawn (%s)" % [txt, String(chk["at"])]
	return ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q74(lv, t)
	ValleyLife.QE("valley_skills_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q74(lv: Node, t: Dictionary) -> bool:
	if String(t.get("id", "")) != TRAINER_ID:
		return false
	open_trainer_card(lv)
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q74(lv, dt)
	ValleyLife.QE("valley_skills_life.on_valley_tick", _qt)


func on_valley_tick_q74(lv: Node, dt: float) -> void:
	_lv = lv
	_clock += dt
	_since_toast += dt
	_bind_surfaces(lv)
	_acc += dt
	if _acc >= APPLY_EVERY_S:
		_acc = 0.0
		apply_felt_mods(lv)
		_watch_levels(lv)
		_watch_post(lv)
	_pump_toasts(lv)
	_stand_trainer(lv)
	_pay_owed_time(lv)


## Work taken under a day's bound (a shift, a grooming, a lesson: ValleySkillLessons) owes the clock its minutes; they are run
## here through the living clock (ValleyLawLife.pass_minutes, the path sleep and the law's waits use). MULTIPLAYER
## Rule 8: only a single player moves the shared clock (ValleySurfaces day_labour keeps the same rule).
var last_paid_min := 0

func _pay_owed_time(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_pay_owed_time_q74(lv)
	ValleyLife.QE("valley_skills_life._pay_owed_time", _qt)


func _pay_owed_time_q74(lv: Node) -> void:
	var s := _session(lv)
	var bl := ValleySkillLessons.of(s) if s != null else null
	if bl == null:
		return
	var owed := bl.take_owed_minutes(_slot(lv))
	if owed <= 0 or s.surfaces == null or s.surfaces.slots.count() > 1:
		return
	last_paid_min = owed
	if ValleyOrientation.behind_card(lv):
		ValleyLawLife.pass_hours(lv, owed, func() -> void: pass, ValleyOrientation.WORK_TITLE, ValleyOrientation.WAIT_LINE)
	else:
		last_paid_min = ValleyLawLife.pass_minutes(lv, owed)


var _trainer_body: StandIns = null

## The drill-master himself, at his post by the ring, waster in hand, facing the way people come.
func _stand_trainer(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_stand_trainer_q74(lv)
	ValleyLife.QE("valley_skills_life._stand_trainer", _qt)


func _stand_trainer_q74(lv: Node) -> void:
	if not StandIns.shown() or (_trainer_body != null and is_instance_valid(_trainer_body)):
		return
	var at := trainer_pos(lv)
	if not at.is_finite():
		return
	_trainer_body = StandIns.make(lv, "DrillMaster")
	_trainer_body.person("drill_master", {"role": &"guard", "gear_kit": &"sergeant", "sex": &"m", "age_band": &"elder"}, at,
		StandIns.yaw_to(at, Vector3(at.x - 6.0, 0.0, at.z - 1.0)), &"idle_look", &"waster")


# ------------------------------------------------------------------ (a) felt in play

## The loyal companions at the player's side, folded in after the hand and the tree (ValleyCompanionLife.bond_mods). A
## test plants its faults here.
var bond_fn: Callable = ValleyCompanionLife.bond_mods


## Puts the weapon in hand's felt modifiers on the player's own body. Returns what was applied ({} = untrained).
func apply_felt_mods(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = apply_felt_mods_q74(lv)
	ValleyLife.QE("valley_skills_life.apply_felt_mods", _qt)
	return _qr


func apply_felt_mods_q74(lv: Node) -> Dictionary:
	var actor := lv.get(&"player_actor") as RigActor
	var ws := _ws(lv)
	if actor == null or not is_instance_valid(actor) or ws == null:
		return {}
	var key := weapon_key(lv)
	var mods: Dictionary = ws.felt_combat_mods(_slot(lv), key) if key != "" else {}
	var sk := ValleySkillBookLife.of(lv)
	if sk != null and sk.book() != null:
		mods = ValleySkillBookLife.weapon_felt(sk.book(), _slot(lv), mods)  # cloud SK: the tree's weapon keys
	var pr: Variant = _session(lv).get(&"progression")
	if pr != null:
		mods = bond_fn.call((pr as Object).get(&"companion_party"), lv.get_node_or_null(ValleyWarBand.NODE_NAME), _slot(lv), mods)
	actor.skill_mods = mods
	if actor.fsm != null:
		actor.fsm.draw_speed_mult = float(mods.get("draw_mult", 1.0)) if String(mods.get("family", "")) == "ranged" else 1.0
	last_mods = mods
	return mods


# ------------------------------------------------------------------ (b) the world answers

func _watch_levels(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_watch_levels_q74(lv)
	ValleyLife.QE("valley_skills_life._watch_levels", _qt)


func _watch_levels_q74(lv: Node) -> void:
	var ws := _ws(lv)
	var slot := _slot(lv)
	if ws == null or not ws.has_slot(slot):
		return
	var fresh := ws != _ws_seen or slot != _slot_seen
	if fresh:
		_queue.clear()        # a load: what was queued before it (a shift's smithing line) happened in another past
	_ws_seen = ws
	_slot_seen = slot
	if ws.perk_gate.is_valid():
		return  # cloud SK: the skill tree tells of weapon levels and perks (ValleySkillBookLife)
	for fam: String in WeaponSkills.CANONICAL_FAMILIES:
		var sk := ws.get_skill(slot, fam)
		var lvl := int(sk.get("level", 0))
		var perks: Array = (sk.get("unlocked_perks", []) as Array).duplicate()
		if not fresh and _levels.has(fam):
			var was_perks: Array = _perks.get(fam, [])
			var got_perk := false
			for pid_v: Variant in perks:
				if not was_perks.has(pid_v):
					got_perk = true
					var pname := String((ws.perks_by_id.get(String(pid_v), {}) as Dictionary).get("display_name", String(pid_v)))
					_queue_toast(fam, "perk", "Your %s is sharper: %s." % [String(FAMILY_WORK.get(fam, fam)), pname])
			if not got_perk and lvl > int(_levels[fam]):
				_queue_toast(fam, "level", "Your %s improves (%d)." % [String(FAMILY_WORK.get(fam, fam)), lvl])
		_levels[fam] = lvl
		_perks[fam] = perks


## AUDIT_1 round 2 (R8): the timber post teaches only up to WeaponSkills.DUMMY_MAX_LEVEL (the anti-cheese rule); a
## blow there that teaches nothing says so, once a family a session, so the player knows where the rest is learnt.
var _post_seen: Variant = null
var _post_told: Dictionary = {}         # family -> true

func _watch_post(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_watch_post_q74(lv)
	ValleyLife.QE("valley_skills_life._watch_post", _qt)


func _watch_post_q74(lv: Node) -> void:
	var eco := ValleyEconomyBinding.of(lv)
	if eco == null:
		return
	var u: Dictionary = eco.last_skill_use
	if u.is_empty() or is_same(u, _post_seen):
		return
	_post_seen = u
	var fam := String(u.get("family", ""))
	var why := String(u.get("cap_reason", ""))
	if String(u.get("target_kind", "")) != "training_dummy" or int(u.get("xp_gained", 0)) > 0 or fam == "" or _post_told.has(fam):
		return
	if why != "dummy_level_cap_reached" and why != "dummy_xp_cap_reached":
		return
	_post_told[fam] = true
	var work := String(FAMILY_WORK.get(fam, fam))
	var line := "The post has taught your %s all it can (it teaches to level %d). The drill-master and real fights teach the rest." % [work, WeaponSkills.DUMMY_MAX_LEVEL] \
		if why == "dummy_level_cap_reached" else "The post has taught your %s all it can for now. The drill-master and real fights teach the rest." % work
	_queue_toast("post:" + fam, "post", line)


func _queue_toast(fam: String, kind: String, text: String) -> void:
	var _qt := ValleyLife.QB()
	_queue_toast_q74(fam, kind, text)
	ValleyLife.QE("valley_skills_life._queue_toast", _qt)


func _queue_toast_q74(fam: String, kind: String, text: String) -> void:
	if kind == "level":
		for q: Dictionary in _queue:
			if String(q["fam"]) == fam and String(q["kind"]) == "level":
				q["text"] = text              # coalesce: the newest level wins, in the old place in line
				return
	_queue.append({"fam": fam, "kind": kind, "text": text, "at": _clock})
	while _queue.size() > TOAST_QUEUE_MAX:
		var drop := 0
		for i in _queue.size():
			if String(_queue[i]["kind"]) == "level":
				drop = i
				break
		_queue.remove_at(drop)


func _pump_toasts(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_pump_toasts_q74(lv)
	ValleyLife.QE("valley_skills_life._pump_toasts", _qt)


func _pump_toasts_q74(lv: Node) -> void:
	if _queue.is_empty() or _since_toast < TOAST_GAP_S or _clock - float(_queue[0]["at"]) < TOAST_HOLD_S:
		return
	var q: Dictionary = _queue.pop_front()
	_since_toast = 0.0
	toast_log.append(String(q["text"]))
	if toast_log.size() > TOAST_LOG_MAX:
		toast_log.remove_at(0)
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", String(q["text"]))


func pending_toasts() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = pending_toasts_q74()
	ValleyLife.QE("valley_skills_life.pending_toasts", _qt)
	return _qr


func pending_toasts_q74() -> int:
	return _queue.size()


## Seconds of the valley's frames this provider has seen (the toasts' own clock).
func clock_s() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = clock_s_q74()
	ValleyLife.QE("valley_skills_life.clock_s", _qt)
	return _qr


func clock_s_q74() -> float:
	return _clock


# ------------------------------------------------------------------ (c) trades

func _bind_surfaces(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_bind_surfaces_q74(lv)
	ValleyLife.QE("valley_skills_life._bind_surfaces", _qt)


func _bind_surfaces_q74(lv: Node) -> void:
	var s := _session(lv)
	var surf: ValleySurfaces = s.surfaces if s != null else null
	if surf == null or surf == _surf_bound:
		return
	_surf_bound = surf
	surf.command_applied.connect(_on_command_applied)


func _on_command_applied(rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_command_applied_q74(rec)
	ValleyLife.QE("valley_skills_life._on_command_applied", _qt)


func _on_command_applied_q74(rec: Dictionary) -> void:
	if _lv == null or not is_instance_valid(_lv) or StringName(rec.get("op", &"")) != &"day_labour":
		return
	var slot := _slot(_lv)
	if int(rec.get("player_slot", -1)) != slot:
		return
	var wp := String((rec.get("args", {}) as Dictionary).get("workplace", ""))
	var skill := String(TradeSkills.WORK_FOR_SKILL.get(wp, ""))
	if skill == "":
		return
	var led := ValleyEconomyBinding.of(_lv).ledger()
	var s := _session(_lv)
	if led == null or s == null or s.surfaces == null:
		return
	var before := TradeSkills.level_of(led, slot, skill)
	var res := led.practise_trade(slot, skill, TradeSkills.SHIFT_GAIN, TradeSkills.SHIFT_TEACH_CAP)
	if not bool(res.get("ok", false)):
		return
	var bonus := TradeSkills.shift_bonus_cp(before)
	var sk_book := SkillBook.of(s)
	if wp == "smithy" and sk_book != null:
		bonus += int(sk_book.fx(slot, "smithing.shift_add"))  # cloud SK: the smithing tree's shift pay
	if bonus > 0:
		s.surfaces.credit_coin(slot, bonus)
		if s.purse != null:
			s.purse.reconcile(slot)
	var after := float(res["after"])
	last_shift = {"skill": skill, "before": before, "after": after, "bonus_cp": bonus, "workplace": wp}
	var line := "Smithing %d. The smith adds %s for a skilled hand." % [int(floor(after)), VoiceWords.money(bonus)] if bonus > 0 \
		else "Smithing %d. The smith watches your hammer and says nothing." % int(floor(after))
	if int(floor(after)) > int(floor(before)):
		line = "Your smithing improves (%d). The smith adds %s for a skilled hand." % [int(floor(after)), VoiceWords.money(bonus)]
	elif after <= before:
		line = "Smithing %d. Plain shifts have taught you all they can; the rest is in the crafting." % int(floor(after))
	if sk_book != null and sk_book.has_slot(slot):
		# cloud SK: the skill tree owns the smithing level the player sees (and toasts its rise itself).
		var tl := sk_book.level(slot, "smithing")
		line = ("Smithing %d. The smith adds %d copper for a skilled hand." % [tl, bonus]) if bonus > 0 \
			else ("Smithing %d. The smith watches your hammer and says nothing." % tl)
	_queue_toast("trade:" + skill, "trade", line)


# ------------------------------------------------------------------ (d) the drill-master

func open_trainer_card(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	open_trainer_card_q74(lv)
	ValleyLife.QE("valley_skills_life.open_trainer_card", _qt)


func open_trainer_card_q74(lv: Node) -> void:
	_lv = lv
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "DrillMasterCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_present_card(lv, {})
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _present_card(lv: Node, notice: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_card_q74(lv, notice)
	ValleyLife.QE("valley_skills_life._present_card", _qt)


func _present_card_q74(lv: Node, notice: Dictionary) -> void:
	var s := _session(lv)
	var ws := _ws(lv)
	var lessons := ValleySkillLessons.of(s)
	var slot := _slot(lv)
	if ws == null or lessons == null or not ws.has_slot(slot):
		_card.dismiss()
		return
	var choices: Array = []
	for fam: String in WeaponSkills.CANONICAL_FAMILIES:
		var chk := lessons.can_take(slot, fam)
		var lvl := int(chk["level"])
		var at_cap := String(chk["reason"]) == "cap"
		choices.append({
			"id": "lesson_" + fam,
			"text": "%s (%d): a lesson for %s" % [String(FAMILY_NAME.get(fam, fam)), lvl, VoiceWords.money(int(chk["price_cp"]))] if not at_cap
				else "%s (%d): he has no more to teach" % [String(FAMILY_NAME.get(fam, fam)), lvl],
			"hint": ("Again after dawn (%s)." % String(chk["at"])) if String(chk["reason"]) == "today"
				else "An hour of drill, about one step better. Past %d you learn only in real fights." % ValleySkillLessons.LESSON_MAX_LEVEL,
			"enabled": not at_cap,
		})
	choices.append_array(ValleySkillBookLife.trainer_choices(lv))  # cloud SK: unlearn a chosen weapon perk
	choices.append({"id": "leave", "text": "Thank him and go", "hint": "", "enabled": true})
	_card.present({
		"title": "The Drill-Master",
		"subtitle": "Lessons at the drill ring",
		"body": "A grey veteran leans on the rail. \"I can show you the forms. What you keep, you learn with steel that bites back.\"",
		"facts": [
			{"k": "Your purse", "v": VoiceWords.money(int(s.surfaces.coin_of(slot)))},
			{"k": "Today", "v": "One lesson, an hour long" if lessons.left_today(slot) > 0
				else "Taken: again after dawn (%s)" % String(lessons.bound_check(slot, "lesson")["at"])},
			{"k": "He teaches to", "v": "level %d" % ValleySkillLessons.LESSON_MAX_LEVEL},
		],
		"notice": notice,
		"choices": choices,
		"show_hints": true,
		"realm_material": "forge_iron",
	})


func _on_card_choice(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q74(choice_id)
	ValleyLife.QE("valley_skills_life._on_card_choice", _qt)


func _on_card_choice_q74(choice_id: String) -> void:
	var lv := _lv
	if lv == null or not is_instance_valid(lv):
		return
	if choice_id.begins_with("sk:"):  # cloud SK: the drill-master's retraining
		var sk := ValleySkillBookLife.of(lv)
		var n := sk.trainer_choice(lv, choice_id) if sk != null else {}
		apply_felt_mods(lv)
		_present_card(lv, n)
		return
	if not choice_id.begins_with("lesson_"):
		_card.dismiss()
		return
	var fam := choice_id.trim_prefix("lesson_")
	var res := ValleySkillLessons.of(_session(lv)).take(_slot(lv), fam)
	last_lesson = res
	var work := String(FAMILY_WORK.get(fam, fam))
	var notice := {}
	if bool(res.get("ok", false)):
		notice = {"title": "A Hard Hour", "text": "You paid %s. Sweat and bruises, and your %s improves (%d)." % [VoiceWords.money(int(res["price_cp"])), work, int(res["level"])]}
	else:
		match String(res.get("reason", "")):
			"broke":
				notice = {"title": "No Pay, No Lesson", "text": "The lesson is %s and your purse will not cover it." % VoiceWords.money(int(res.get("price_cp", 0)))}
			"today":
				notice = {"title": "Enough for Today", "text": ValleySkillLessons.of(_session(lv)).refusal_line(_slot(lv), "lesson")}
			"cap":
				notice = {"title": "Nothing More to Teach", "text": "\"I have shown you every form I know. The rest is learned in real fights.\""}
			_:
				notice = {"title": "Not Now", "text": "He shakes his head."}
	apply_felt_mods(lv)
	_present_card(lv, notice)


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q74()
	ValleyLife.QE("valley_skills_life._on_card_dismissed", _qt)


func _on_card_dismissed_q74() -> void:
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)
