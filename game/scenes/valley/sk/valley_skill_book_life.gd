class_name ValleySkillBookLife
extends RefCounted
## Cloud SK: the skill trees lived in the walked valley. A ValleyLife provider ("skill_book"); per LivingValley, for
## its own player slot (lv.local_slot) only. No singletons, no RNG.
##
##  (a) The book: SkillBook.of(session) (GameSession subsystem "skill_book", PLYR per slot). On first sight of the
##      slot it is seeded once (`seed_start`): from the character's creator (attributes, skills, focus) and from any
##      levels an older save already holds (WeaponSkills families, ItemLedger smithing), so old saves carry over.
##  (b) Learning by doing: WeaponSkills.use_recorded (every counted hit, spar and lesson) feeds the weapon skill of the
##      same family; each attribute's hook module (game/scenes/valley/sk/hooks/) feeds its own skills from the
##      valley's own signals and commands.
##  (c) Perks change play: WeaponSkills.perk_gate lets an older weapon perk count only when the tree chose it; the
##      weapon in hand's tree keys are folded into the felt numbers (`weapon_felt`, bounded by FELT_CAPS); every other
##      key is read where it acts (SkillBook.fx at the consumer, listed in docs/cloud/sk/DESIGN.md).
##  (d) Told once and quietly: a level is a short toast, coalesced per skill (the newest wins); a tier opening, new
##      points and reaching the learning limit are one line each. Choices are made by the fire: after a rest, when a
##      choice is waiting, a card offers the two perks of the lowest waiting tier (or "decide later").

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PROVIDER := "skill_book"
const TICK_S := 0.25
const TOAST_GAP_S := 3.0
const TOAST_HOLD_S := 1.5
const TOAST_QUEUE_MAX := 4
const TOAST_LOG_MAX := 32
## Audit 1 item 7 (the first hour: at most four notices in ten minutes, all systems together): the trees speak at
## most NOTICE_BUDGET times in NOTICE_WINDOW_S of play; a choice opening, the limit and new points go before levels.
const NOTICE_BUDGET := 2
const NOTICE_WINDOW_S := 600.0
## A level is told when a skill first starts (level 1) and every LEVEL_TELL_EVERY levels; a tier's own line tells it.
const LEVEL_TELL_EVERY := 5

## The hook modules, one per attribute (each a RefCounted with bind(lv, book, slot) and tick(lv, dt)).
const HOOKS: Array[String] = [
	"res://scenes/valley/sk/hooks/sk_hooks_might.gd",
	"res://scenes/valley/sk/hooks/sk_hooks_finesse.gd",
	"res://scenes/valley/sk/hooks/sk_hooks_grit.gd",
	"res://scenes/valley/sk/hooks/sk_hooks_wits.gd",
	"res://scenes/valley/sk/hooks/sk_hooks_presence.gd",
	"res://scenes/valley/sk/hooks/sk_hooks_lore.gd",
]

## Creator attributes (20..80) -> tree attributes.
const CREATOR_ATTR := {"might": "might", "grace": "finesse", "vigor": "grit", "wits": "wits", "presence": "presence"}
## Creator skills (0..40) -> tree skills (the higher wins where two land on one).
const CREATOR_SKILL := {
	"blade": "blade", "short": "short", "heavy": "heavy", "polearm": "polearm", "ranged": "ranged",
	"unarmed": "unarmed", "athletics": "athletics", "stealth": "roguery", "speech": "charm", "trade": "trade",
	"craft": "smithing", "lore": "stewardship", "riding": "riding",
	"skill.magic.heat": "elements", "skill.magic.cold": "elements", "skill.magic.charge": "elements",
	"skill.magic.water": "mysteries", "skill.magic.earth": "mysteries", "skill.magic.sanctity": "mysteries",
}

var toast_log: Array[String] = []
var last_card: Dictionary = {}
var hooks: Array = []

var _lv: Node = null
var _book: SkillBook = null
var _slot := -1
var _ws_bound: WeaponSkills = null
var _acc := 0.0
var _clock := 0.0
var _since_toast := 999.0
var _queue: Array[Dictionary] = []
var _shown_at: Array[float] = []
var _limit_told: Dictionary = {}
var _card: InteractionCardPresenter = null


static func of(lv: Node) -> ValleySkillBookLife:
	var _qt := ValleyLife.QB()
	var _qr: ValleySkillBookLife = of_q65(lv)
	ValleyLife.QE("valley_skill_book_life.of", _qt)
	return _qr


static func of_q65(lv: Node) -> ValleySkillBookLife:
	var life: Variant = ValleyLife.of(lv) if lv != null else null
	if life == null:
		return null
	var p: Variant = (life as Object).call(&"provider", PROVIDER) if (life as Object).has_method(&"provider") else null
	return p as ValleySkillBookLife


static func _session(lv: Node) -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q65(lv)
	ValleyLife.QE("valley_skill_book_life._session", _qt)
	return _qr


static func _session_q65(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _ws(lv: Node) -> WeaponSkills:
	var _qt := ValleyLife.QB()
	var _qr: WeaponSkills = _ws_q65(lv)
	ValleyLife.QE("valley_skill_book_life._ws", _qt)
	return _qr


static func _ws_q65(lv: Node) -> WeaponSkills:
	var s := _session(lv)
	return s.progression.weapon_skills if s != null and s.progression != null else null


func book() -> SkillBook:
	var _qt := ValleyLife.QB()
	var _qr: SkillBook = book_q65()
	ValleyLife.QE("valley_skill_book_life.book", _qt)
	return _qr


func book_q65() -> SkillBook:
	return _book


func slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = slot_q65()
	ValleyLife.QE("valley_skill_book_life.slot", _qt)
	return _qr


func slot_q65() -> int:
	return _slot


# ------------------------------------------------------------------ binding

## Binds (again) when the session's book or weapon model changed (a load swaps them). Returns the book.
func ensure(lv: Node) -> SkillBook:
	var _qt := ValleyLife.QB()
	var _qr: SkillBook = ensure_q65(lv)
	ValleyLife.QE("valley_skill_book_life.ensure", _qt)
	return _qr


func ensure_q65(lv: Node) -> SkillBook:
	_lv = lv
	var s := _session(lv)
	if s == null:
		return null
	var b := SkillBook.of(s)
	var sl := int(lv.get(&"local_slot"))
	if b == null:
		return null
	if b != _book or sl != _slot:
		_book = b
		_slot = sl
		_limit_told.clear()
		_queue.clear()
		_book.register_slot(_slot)
		_book.skill_rose.connect(_on_rose)
		_book.tier_opened.connect(_on_tier)
		_book.points_gained.connect(_on_points)
		_book.perk_chosen.connect(_on_chosen)
		_bind_hooks(lv)
	var ws := _ws(lv)
	# The New Journey settings player.skill_rate and player.perk_pace (JourneyKnobs puts them on the weapon model) hold for
	# every skill. Before the start is seeded: which tiers a start has open is a matter of the pace.
	if ws != null and not (is_equal_approx(_book.rate_mult, ws.skill_rate) and is_equal_approx(_book.pace_mult, ws.perk_pace)):
		_book.configure({"skill_speed": ws.skill_rate, "perk_pace": ws.perk_pace})
	_book.skill_mult = SpellCraft.practice_mult(lv.get(&"session") as Object)      # magic.learning_speed
	if not _book.is_seeded(_slot):
		seed_start(lv)
	SkActs.of(lv)                       # the acts that answer to a key (docs/cloud/sk/ACTS.md)
	if ws != null and ws != _ws_bound:
		_ws_bound = ws
		ws.perk_gate = Callable(_book, &"legacy_allowed")
		ws.use_recorded.connect(_on_weapon_use)
	elif ws != null and not ws.perk_gate.is_valid():
		ws.perk_gate = Callable(_book, &"legacy_allowed")
	return _book


func _bind_hooks(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_bind_hooks_q65(lv)
	ValleyLife.QE("valley_skill_book_life._bind_hooks", _qt)


func _bind_hooks_q65(lv: Node) -> void:
	for old: Object in hooks:
		if old.has_method(&"unbind"):
			old.call(&"unbind")
	hooks.clear()
	for path: String in HOOKS:
		if not ResourceLoader.exists(path):
			continue
		var scr: Variant = load(path)
		if not (scr is Script):
			continue
		var h: Object = (scr as Script).new()
		if h.has_method(&"bind"):
			h.call(&"bind", lv, _book, _slot)
		hooks.append(h)


## A hook module by its attribute id ("might" ... "lore"), or null.
func hook(attr_id: String) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = hook_q65(attr_id)
	ValleyLife.QE("valley_skill_book_life.hook", _qt)
	return _qr


func hook_q65(attr_id: String) -> Object:
	for h: Object in hooks:
		if String(h.get(&"ATTRIBUTE")) == attr_id:
			return h
	return null


# ------------------------------------------------------------------ (a) the start

const CRAFT_OF_ANYBODY := 40      # ItemLedger.join_player

## Seeds the slot once: the creator's attributes and skills, any levels an older save holds, then a focus point in
## each of the three strongest skills. Choices for tiers those levels open are left to the player (by the fire).
func seed_start(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	seed_start_q65(lv)
	ValleyLife.QE("valley_skill_book_life.seed_start", _qt)


func seed_start_q65(lv: Node) -> void:
	var s := _session(lv)
	var b := _book
	var opts := {"attrs": {}, "levels": {}, "focus": {}}
	var creator: Dictionary = {}
	if s != null and s.get(&"journey") is Dictionary:
		creator = (s.journey as Dictionary).get("creator", {}) if (s.journey as Dictionary).get("creator") is Dictionary else {}
	var der: Dictionary = creator.get("derived", {}) if creator.get("derived") is Dictionary else {}
	for k: Variant in (der.get("attributes", {}) as Dictionary):
		var to := String(CREATOR_ATTR.get(String(k), ""))
		if to != "":
			opts["attrs"][to] = clampi(1 + int(floor((float(der["attributes"][k]) - 20.0) / 20.0)), 1, 4)
	for k: Variant in (der.get("skills", {}) as Dictionary):
		var to := String(CREATOR_SKILL.get(String(k), ""))
		if to != "":
			opts["levels"][to] = maxi(int(opts["levels"].get(to, 0)), int(der["skills"][k]))
	# An older save's (or the creator's seeded) weapon levels: the same number carries over.
	var ws := _ws(lv)
	if ws != null and ws.has_slot(_slot):
		for fam: String in WeaponSkills.CANONICAL_FAMILIES:
			opts["levels"][fam] = maxi(int(opts["levels"].get(fam, 0)), int(ws.get_skill(_slot, fam).get("level", 0)))
	var led: ItemLedger = ValleyEconomyBinding.of(lv).ledger() if lv != null else null
	if led != null:
		# The hand every body starts with (ItemLedger: craft 40) is not a smith's: it made each hero a smith before anything else.
		# Only what was practised beyond it (an older save) carries over; a life that was a smith's says so itself above.
		var craft := int(TradeSkills.level_of(led, _slot, "craft"))
		if craft > CRAFT_OF_ANYBODY:
			opts["levels"]["smithing"] = maxi(int(opts["levels"].get("smithing", 0)), craft)
	var ranked: Array = (opts["levels"] as Dictionary).keys()
	ranked.sort_custom(func(x: Variant, y: Variant) -> bool:
		var lx := int(opts["levels"][x])
		var ly := int(opts["levels"][y])
		return lx > ly or (lx == ly and String(x) < String(y)))
	for i in mini(3, ranked.size()):
		if int(opts["levels"][ranked[i]]) > 0:
			opts["focus"][String(ranked[i])] = 1
	# A taken-over person (journey.adopt_person) comes with a life already lived: their trade's tree (rule P8 archetype).
	if s != null and s.get(&"journey") is Dictionary and int((s.journey as Dictionary).get("adopt_person", 0)) > 0:
		var arch := takeover_archetype(b, str(s.journey).to_lower())
		var tree := b.npc_tree(arch, int(b.rules.get("takeover_level", 60)), int(s.journey["adopt_person"]))
		for k: Variant in (tree["levels"] as Dictionary):
			opts["levels"][String(k)] = maxi(int(opts["levels"].get(String(k), 0)), int(tree["levels"][k]))
		opts["takeover"] = arch
	b.seed_slot(_slot, opts)
	if opts.has("takeover"):
		var tree2 := b.npc_tree(String(opts["takeover"]), int(b.rules.get("takeover_level", 60)), int(s.journey["adopt_person"]))
		for pid_v: Variant in tree2["perks"]:
			var pp: Dictionary = b.perks.get(String(pid_v), {})
			if not pp.is_empty():
				b.choose(_slot, String(pp["skill"]), int(pp["tier"]), String(pid_v))
	# An older save's weapon perks were earned: keep them as the tree's choice at those tiers.
	if ws != null and ws.has_slot(_slot):
		for fam: String in WeaponSkills.CANONICAL_FAMILIES:
			for pid_v: Variant in (ws.get_skill(_slot, fam).get("unlocked_perks", []) as Array):
				var tp := b.perk_for_legacy(String(pid_v))
				if tp != "":
					b.choose(_slot, String(b.perks[tp]["skill"]), int(b.perks[tp]["tier"]), tp)
	# A start comes with its trees grown: a tier its starting levels already opened is chosen (side a, the plain way
	# of that background), so the first night asks nothing (audit 1 item 7: no new system in the first hour that the
	# player did not seek). A teacher unlearns any of them later.
	for p: Dictionary in b.pending(_slot):
		b.choose(_slot, String(p["skill"]), int(p["tier"]), "a")
	b.mark_seeded(_slot)


## A take-over's archetype: the first word of rules `takeover_roles` ([[word, archetype], ...]) found in their journey.
static func takeover_archetype(b: SkillBook, text: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = takeover_archetype_q65(b, text)
	ValleyLife.QE("valley_skill_book_life.takeover_archetype", _qt)
	return _qr


static func takeover_archetype_q65(b: SkillBook, text: String) -> String:
	for row_v: Variant in b.rules.get("takeover_roles", []):
		var row: Array = row_v
		if text.contains(String(row[0])):
			return String(row[1])
	return String(b.rules.get("takeover_default", "warrior"))


# ------------------------------------------------------------------ (b) learning by doing

func _on_weapon_use(player_slot: int, family: String, result: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_weapon_use_q65(player_slot, family, result)
	ValleyLife.QE("valley_skill_book_life._on_weapon_use", _qt)


func _on_weapon_use_q65(player_slot: int, family: String, result: Dictionary) -> void:
	if _book == null or player_slot != _slot:
		return
	var src := "weapon_hit:" + family
	# The weapon model's XP carries player.skill_rate already, and the book applies it itself: once is what was asked for.
	var won := float(result.get("xp_gained", 0)) / maxf(_ws_bound.skill_rate if _ws_bound != null else 1.0, 0.01)
	if _book.sources.has(src):
		_book.use(_slot, src, won)
	elif _book.skills.has(family):
		_book.practise(_slot, family, won, "weapon_hit")


## The weapon in hand's tree keys folded into WeaponSkills' felt numbers, bounded by WeaponSkills.FELT_CAPS.
static func weapon_felt(b: SkillBook, player_slot: int, mods: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = weapon_felt_q65(b, player_slot, mods)
	ValleyLife.QE("valley_skill_book_life.weapon_felt", _qt)
	return _qr


static func weapon_felt_q65(b: SkillBook, player_slot: int, mods: Dictionary) -> Dictionary:
	if b == null or mods.is_empty():
		return mods
	var fam := String(mods.get("family", ""))
	if fam == "" or not b.skills.has(fam):
		return mods
	var out := mods.duplicate()
	var caps := WeaponSkills.FELT_CAPS
	out["stamina_mult"] = snappedf(clampf(float(mods.get("stamina_mult", 1.0)) * b.fx(player_slot, fam + ".stamina_mult"), float(caps["stamina_mult_min"]), 1.0), 0.0001)
	out["poise_mult"] = snappedf(clampf(float(mods.get("poise_mult", 1.0)) * b.fx(player_slot, fam + ".poise_mult"), 1.0, float(caps["poise_mult_max"])), 0.0001)
	out["pierce_add"] = snappedf(clampf(float(mods.get("pierce_add", 0.0)) + b.fx(player_slot, fam + ".pierce_add"), 0.0, float(caps["pierce_add_max"])), 0.0001)
	out["reach_add_m"] = snappedf(clampf(float(mods.get("reach_add_m", 0.0)) + b.fx(player_slot, fam + ".reach_add_m"), 0.0, float(caps["reach_add_max_m"])), 0.0001)
	out["draw_mult"] = snappedf(clampf(float(mods.get("draw_mult", 1.0)) * b.fx(player_slot, fam + ".draw_mult"), 1.0, float(caps["draw_mult_max"])), 0.0001)
	out["tree_level"] = b.level(player_slot, fam)
	return out


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(_lv: Node, _pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q65(_lv, _pos, _fwd)
	ValleyLife.QE("valley_skill_book_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q65(_lv: Node, _pos: Vector3, _fwd: Vector3) -> Array:
	return []


func interact_prompt(_lv: Node, _t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q65(_lv, _t)
	ValleyLife.QE("valley_skill_book_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q65(_lv: Node, _t: Dictionary) -> String:
	return ""


func use_interact_target(_lv: Node, _t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q65(_lv, _t)
	ValleyLife.QE("valley_skill_book_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q65(_lv: Node, _t: Dictionary) -> bool:
	return false


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q65(lv, dt)
	ValleyLife.QE("valley_skill_book_life.on_valley_tick", _qt)


func on_valley_tick_q65(lv: Node, dt: float) -> void:
	_clock += dt
	_since_toast += dt
	_acc += dt
	if _acc >= TICK_S:
		_acc = 0.0
		if ensure(lv) == null:
			return
		for h: Object in hooks:
			if h.has_method(&"tick"):
				h.call(&"tick", lv, TICK_S)
		_watch_rest(lv)
	_pump_toasts(lv)


# ------------------------------------------------------------------ (d) the world tells you, once and quietly

func _skill_word(skill_id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _skill_word_q65(skill_id)
	ValleyLife.QE("valley_skill_book_life._skill_word", _qt)
	return _qr


func _skill_word_q65(skill_id: String) -> String:
	var w := _book.word("skills", skill_id, "work")
	return w if w != "" else _book.word("skills", skill_id).to_lower()


func _on_rose(player_slot: int, skill_id: String, lvl: int) -> void:
	var _qt := ValleyLife.QB()
	_on_rose_q65(player_slot, skill_id, lvl)
	ValleyLife.QE("valley_skill_book_life._on_rose", _qt)


func _on_rose_q65(player_slot: int, skill_id: String, lvl: int) -> void:
	if player_slot != _slot:
		return
	if (lvl == 1 or lvl % LEVEL_TELL_EVERY == 0) and lvl % _book.tier_step() != 0:
		_queue_toast(skill_id, "level", _book.line("rose") % [_skill_word(skill_id), lvl])
	if lvl >= _book.limit(_slot, skill_id) and not _limit_told.get(skill_id, false):
		_limit_told[skill_id] = true
		var a := _book.attribute_of(skill_id)
		_queue_toast(skill_id, "limit", _book.line("at_limit") % [_skill_word(skill_id), _book.word("attributes", a).to_lower(), _book.word("attributes", a).to_lower()])


func _on_tier(player_slot: int, skill_id: String, tier: int) -> void:
	var _qt := ValleyLife.QB()
	_on_tier_q65(player_slot, skill_id, tier)
	ValleyLife.QE("valley_skill_book_life._on_tier", _qt)


func _on_tier_q65(player_slot: int, skill_id: String, tier: int) -> void:
	if player_slot == _slot:
		_queue_toast(skill_id, "tier", _book.line("tier") % [_skill_word(skill_id), tier * _book.tier_step()])


func _on_points(player_slot: int, kind: String, count: int) -> void:
	var _qt := ValleyLife.QB()
	_on_points_q65(player_slot, kind, count)
	ValleyLife.QE("valley_skill_book_life._on_points", _qt)


func _on_points_q65(player_slot: int, kind: String, count: int) -> void:
	if player_slot != _slot or count <= 0:
		return
	var what := ScreenWords.w("valley.skill_book_life.focus", {"count": count}) if kind == "focus" else ScreenWords.w("valley.skill_book_life.attribute", {"count": count})
	_queue_toast("points", "points", _book.line("points") % what)


func _on_chosen(player_slot: int, _skill_id: String, _tier: int, perk_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_chosen_q65(player_slot, _skill_id, _tier, perk_id)
	ValleyLife.QE("valley_skill_book_life._on_chosen", _qt)


func _on_chosen_q65(player_slot: int, _skill_id: String, _tier: int, perk_id: String) -> void:
	if player_slot == _slot:
		_limit_told.clear()
		last_card["chosen"] = perk_id


func _queue_toast(key: String, kind: String, text: String) -> void:
	var _qt := ValleyLife.QB()
	_queue_toast_q65(key, kind, text)
	ValleyLife.QE("valley_skill_book_life._queue_toast", _qt)


func _queue_toast_q65(key: String, kind: String, text: String) -> void:
	for q: Dictionary in _queue:
		if String(q["key"]) == key and String(q["kind"]) == kind:
			q["text"] = text
			return
	_queue.append({"key": key, "kind": kind, "text": text, "at": _clock})
	while _queue.size() > TOAST_QUEUE_MAX:
		var drop := 0
		for i in _queue.size():
			if String(_queue[i]["kind"]) == "level":
				drop = i
				break
		_queue.remove_at(drop)


func _pump_toasts(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_pump_toasts_q65(lv)
	ValleyLife.QE("valley_skill_book_life._pump_toasts", _qt)


func _pump_toasts_q65(lv: Node) -> void:
	if _queue.is_empty() or _since_toast < TOAST_GAP_S:
		return
	while not _shown_at.is_empty() and _clock - _shown_at[0] > NOTICE_WINDOW_S:
		_shown_at.remove_at(0)
	if _shown_at.size() >= NOTICE_BUDGET:
		return
	var pick := 0
	for i in _queue.size():
		if String(_queue[i]["kind"]) != "level":
			pick = i
			break
	if _clock - float(_queue[pick]["at"]) < TOAST_HOLD_S:
		return
	var q: Dictionary = _queue[pick]
	_queue.remove_at(pick)
	_shown_at.append(_clock)
	_since_toast = 0.0
	toast_log.append(String(q["text"]))
	if toast_log.size() > TOAST_LOG_MAX:
		toast_log.remove_at(0)
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", String(q["text"]))


func pending_toasts() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = pending_toasts_q65()
	ValleyLife.QE("valley_skill_book_life.pending_toasts", _qt)
	return _qr


func pending_toasts_q65() -> int:
	return _queue.size()


# ------------------------------------------------------------------ choosing, by the fire

func _rest_count(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _rest_count_q65(lv)
	ValleyLife.QE("valley_skill_book_life._rest_count", _qt)
	return _qr


func _rest_count_q65(lv: Node) -> int:
	var s := _session(lv)
	if s == null or s.surfaces == null:
		return -1
	return int(s.surfaces.player_state(_slot).get("rest_count", 0))


## After a night (any bed: the Flagon's room inside or out, a home, a camp) the card offers a waiting perk, once a night.
## The night last offered is kept in the book (saved), so a night slept in another scene (the Flagon's interior swaps
## the valley out) is still answered when the valley comes back.
func _watch_rest(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_watch_rest_q65(lv)
	ValleyLife.QE("valley_skill_book_life._watch_rest", _qt)


func _watch_rest_q65(lv: Node) -> void:
	var rc := _rest_count(lv)
	if rc < 0:
		return
	var st := _book.state(_slot)
	if not st.has("offered_rest"):
		st["offered_rest"] = rc        # a fresh book or an older save: nights before now were not ours to answer
		return
	if rc <= int(st["offered_rest"]) or card_open() or _modal_busy(lv):
		return
	st["offered_rest"] = rc
	# Only a waiting perk opens the card by itself; free points are offered after the perks in the same card (and on
	# the skill screen), so a night with only points to spend stays quiet and nothing holds the player's keys.
	if not _book.pending(_slot).is_empty():
		open_choice_card(lv)


## True while another card or panel holds the player (the choice waits for a quiet moment).
func _modal_busy(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _modal_busy_q65(lv)
	ValleyLife.QE("valley_skill_book_life._modal_busy", _qt)
	return _qr


func _modal_busy_q65(lv: Node) -> bool:
	var orch: Variant = lv.get(&"hud_orchestrator")
	var c: Variant = (orch as Object).get(&"interaction_card") if orch != null else null
	return c != null and is_instance_valid(c) and bool((c as Object).call(&"is_open"))


func open_choice_card(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = open_choice_card_q65(lv)
	ValleyLife.QE("valley_skill_book_life.open_choice_card", _qt)
	return _qr


func open_choice_card_q65(lv: Node) -> bool:
	_lv = lv
	if ensure(lv) == null or not _has_choices():
		return false
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "SkillChoiceCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(lv.get(&"hud_orchestrator"), _slot)
	_present(lv, {})
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)
	return true


func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q65()
	ValleyLife.QE("valley_skill_book_life.card_open", _qt)
	return _qr


func card_open_q65() -> bool:
	return _card != null and is_instance_valid(_card) and not last_card.is_empty() and bool(last_card.get("open", false))


func _has_choices() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _has_choices_q65()
	ValleyLife.QE("valley_skill_book_life._has_choices", _qt)
	return _qr


func _has_choices_q65() -> bool:
	var pts := _book.free_points(_slot)
	return not _book.pending(_slot).is_empty() or int(pts["focus"]) > 0 or int(pts["attr"]) > 0


## The skills most practised (by XP earned in play), best first, at most `n`.
func practised_skills(n: int) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = practised_skills_q65(n)
	ValleyLife.QE("valley_skill_book_life.practised_skills", _qt)
	return _qr


func practised_skills_q65(n: int) -> Array[String]:
	var pr: Dictionary = {}
	for s: String in _book.skill_order:
		var x := _book.xp(_slot, s)
		if x > 0.0:
			pr[s] = x
	var ks: Array = pr.keys()
	ks.sort_custom(func(x: Variant, y: Variant) -> bool: return float(pr[x]) > float(pr[y]) or (float(pr[x]) == float(pr[y]) and String(x) < String(y)))
	var out: Array[String] = []
	for k: Variant in ks.slice(0, n):
		out.append(String(k))
	return out


## Free points, by the fire: focus into the skills you practise most; strength into their attributes.
func _present_points(notice: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_points_q65(notice)
	ValleyLife.QE("valley_skill_book_life._present_points", _qt)


func _present_points_q65(notice: Dictionary) -> void:
	var pts := _book.free_points(_slot)
	var choices: Array = []
	var fmax := int(_book.rules.get("focus_max", 5))
	var amax := int(_book.rules.get("attr_max", 10))
	var top := practised_skills(4)
	if int(pts["focus"]) > 0:
		for sk: String in top:
			var f := _book.focus(_slot, sk)
			choices.append({"id": "focus:" + sk, "text": ScreenWords.w("valley.skill_book_life.focus_on_of", {"book": _book.word("skills", sk), "f": int(f), "fmax": fmax}),
				"hint": ScreenWords.w("valley.skill_book_life.learn_it_faster_and_further_its", {"per_focus": mini(_book.level_cap(), _book.limit(_slot, sk) + int(_book.rules.get("limit", {}).get("per_focus", 30)))}),
				"enabled": f < fmax})
	if int(pts["attr"]) > 0:
		var seen := {}
		for sk: String in top:
			var a := _book.attribute_of(sk)
			if seen.has(a):
				continue
			seen[a] = true
			choices.append({"id": "attr:" + a, "text": ScreenWords.w("valley.skill_book_life.grow_in", {"book": _book.word("attributes", a), "book2": int(_book.attr(_slot, a))}),
				"hint": _book.word("attributes", a, "doc"), "enabled": _book.attr(_slot, a) < amax})
	choices.append({"id": "later", "text": ScreenWords.w("valley.skill_book_life.decide_later"), "hint": "", "enabled": true})
	last_card = {"open": true, "points": true, "focus": int(pts["focus"]), "attr": int(pts["attr"])}
	_card.present({
		"title": _book.line("reflect_title"),
		"subtitle": ScreenWords.w("valley.skill_book_life.growing"),
		"body": _book.line("reflect_body"),
		"facts": [{"k": ScreenWords.w("valley.skill_book_life.focus_to_give"), "v": str(int(pts["focus"]))}, {"k": ScreenWords.w("valley.skill_book_life.attribute_to_give"), "v": str(int(pts["attr"]))}],
		"notice": notice,
		"choices": choices,
		"show_hints": true,
		"realm_material": "parchment",
	})


func _present(_lv_arg: Node, notice: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_q65(_lv_arg, notice)
	ValleyLife.QE("valley_skill_book_life._present", _qt)


func _present_q65(_lv_arg: Node, notice: Dictionary) -> void:
	var pend := _book.pending(_slot)
	if pend.is_empty():
		var pts := _book.free_points(_slot)
		if (int(pts["focus"]) > 0 or int(pts["attr"]) > 0) and not practised_skills(1).is_empty():
			_present_points(notice)
			return
		last_card = {"open": false}
		_card.dismiss()
		return
	var p: Dictionary = pend[0]
	var sk := String(p["skill"])
	var choices: Array = []
	for side: String in ["a", "b"]:
		var pid := String(p[side])
		choices.append({"id": "perk:" + pid, "text": _book.word("perks", pid), "hint": _book.word("perks", pid, "doc"), "enabled": true})
	choices.append({"id": "later", "text": ScreenWords.w("valley.skill_book_life.decide_later"), "hint": "", "enabled": true})
	last_card = {"open": true, "skill": sk, "tier": int(p["tier"]), "a": String(p["a"]), "b": String(p["b"]), "waiting": pend.size()}
	_card.present({
		"title": _book.line("reflect_title"),
		"subtitle": "%s %d" % [_book.word("skills", sk), int(p["tier"]) * _book.tier_step()],
		"body": _book.line("reflect_body"),
		"facts": [
			{"k": ScreenWords.w("valley.skill_book_life.choices_waiting"), "v": str(pend.size())},
			{"k": ScreenWords.w("valley.skill_book_life.learning_limit"), "v": str(_book.limit(_slot, sk))},
		],
		"notice": notice,
		"choices": choices,
		"show_hints": true,
		"realm_material": "parchment",
	})


## The card's choice (also what a test's player presses): "perk:<id>" chooses, "later" closes.
func choose_on_card(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	choose_on_card_q65(choice_id)
	ValleyLife.QE("valley_skill_book_life.choose_on_card", _qt)


func choose_on_card_q65(choice_id: String) -> void:
	_on_card_choice(choice_id)


func _on_card_choice(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q65(choice_id)
	ValleyLife.QE("valley_skill_book_life._on_card_choice", _qt)


func _on_card_choice_q65(choice_id: String) -> void:
	if _book == null or _card == null:
		return
	if choice_id.begins_with("focus:") or choice_id.begins_with("attr:"):
		var what := choice_id.get_slice(":", 1)
		var r := _book.add_focus(_slot, what) if choice_id.begins_with("focus:") else _book.raise_attribute(_slot, what)
		var nm := _book.word("skills", what) if choice_id.begins_with("focus:") else _book.word("attributes", what)
		_present(_lv, {"title": nm, "text": _book.line("chosen") % nm} if bool(r.get("ok", false)) else {})
		return
	if not choice_id.begins_with("perk:"):
		last_card = {"open": false}
		_card.dismiss()
		return
	var pid := choice_id.trim_prefix("perk:")
	var p: Dictionary = _book.perks.get(pid, {})
	if p.is_empty():
		return
	var res := _book.choose(_slot, String(p["skill"]), int(p["tier"]), pid)
	var notice := {}
	if bool(res.get("ok", false)):
		notice = {"title": _book.word("perks", pid), "text": _book.line("chosen") % _book.word("perks", pid)}
	_present(_lv, notice)


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q65()
	ValleyLife.QE("valley_skill_book_life._on_card_dismissed", _qt)


func _on_card_dismissed_q65() -> void:
	last_card["open"] = false
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ the drill-master retrains (a teacher's unpicking)

## Choices the drill-master's card adds: set aside the highest chosen tier of each weapon skill, for a price and a
## day of practice. ids "sk:unpick:<skill>:<tier>".
static func trainer_choices(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = trainer_choices_q65(lv)
	ValleyLife.QE("valley_skill_book_life.trainer_choices", _qt)
	return _qr


static func trainer_choices_q65(lv: Node) -> Array:
	var me := of(lv)
	if me == null or me.ensure(lv) == null:
		return []
	var b := me.book()
	var s := _session(lv)
	var coin := int(s.surfaces.coin_of(me.slot())) if s != null and s.surfaces != null else 0
	var out: Array = []
	var bl := ValleySkillLessons.of(s) if s != null else null
	var day_free := bl == null or bool(bl.bound_check(me.slot(), "lesson")["ok"])
	for fam: String in WeaponSkills.CANONICAL_FAMILIES:
		if not b.skills.has(fam):
			continue
		for t in range(b.tier_count(), 0, -1):
			var pid := b.chosen(me.slot(), fam, t)
			if pid == "":
				continue
			var price := b.unpick_price(t)
			out.append({"id": "sk:unpick:%s:%d" % [fam, t],
				"text": ScreenWords.w("valley.skill_book_life.unlearn_copper", {"b": b.word("perks", pid), "price": int(price)}),
				"hint": bl.refusal_line(me.slot(), "lesson") if not day_free
					else _no_pay_line(price) if coin < price
					else ScreenWords.w("valley.skill_book_life.he_drills_the_habit_out_of_you", {"hours": ValleySkillLessons.UNPICK_MINUTES / 60}),
				"enabled": day_free and coin >= price})
			break
	return out


static func _no_pay_line(price: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _no_pay_line_q65(price)
	ValleyLife.QE("valley_skill_book_life._no_pay_line", _qt)
	return _qr


static func _no_pay_line_q65(price: int) -> String:
	return ScreenWords.w("valley.skill_book_life.unlearning_is_copper_and_your", {"price": price})


## The drill-master's answer to an "sk:" choice: {title, text} for the card's notice.
func trainer_choice(lv: Node, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = trainer_choice_q65(lv, choice_id)
	ValleyLife.QE("valley_skill_book_life.trainer_choice", _qt)
	return _qr


func trainer_choice_q65(lv: Node, choice_id: String) -> Dictionary:
	var parts := choice_id.split(":")
	if parts.size() != 4 or parts[1] != "unpick" or ensure(lv) == null:
		return {"title": ScreenWords.w("valley.skills_life.not_now"), "text": ScreenWords.w("valley.skills_life.he_shakes_his_head")}
	var skill := parts[2]
	var tier := int(parts[3])
	var s := _session(lv)
	var price := _book.unpick_price(tier)
	if s == null or s.surfaces == null or int(s.surfaces.coin_of(_slot)) < price:
		return {"title": ScreenWords.w("valley.skills_life.no_pay_no_lesson"), "text": _no_pay_line(price)}
	var bl := ValleySkillLessons.of(s)
	if not bool(bl.bound_check(_slot, "lesson")["ok"]):
		return {"title": ScreenWords.w("valley.skill_book_life.enough_for_today"), "text": bl.refusal_line(_slot, "lesson")}
	var was := _book.chosen(_slot, skill, tier)
	var res := _book.retrain(_slot, skill, tier)
	if not bool(res.get("ok", false)):
		return {"title": ScreenWords.w("valley.skills_life.not_now"), "text": ScreenWords.w("valley.skill_book_life.there_is_nothing_there_to")}
	s.surfaces.credit_coin(_slot, -price)
	if s.purse != null:
		s.purse.reconcile(_slot)
	bl.bound_take(_slot, "lesson", ValleySkillLessons.UNPICK_MINUTES)
	last_card["unpicked"] = was
	return {"title": ScreenWords.w("valley.skill_book_life.old_habits"), "text": ScreenWords.w("valley.skill_book_life.a_long_day_of_drills_is_gone", {"book": _book.word("perks", was)})}
