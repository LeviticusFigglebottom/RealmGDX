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
	var zzt := Time.get_ticks_usec()
	var life: Variant = ValleyLife.of(lv) if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd of:73")
	if life == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd of:75")
	var p: Variant = (life as Object).call(&"provider", PROVIDER) if (life as Object).has_method(&"provider") else null
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd of:76")
	return p as ValleySkillBookLife


static func _session(lv: Node) -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as ValleySession if lv != null else null


static func _ws(lv: Node) -> WeaponSkills:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _ws:85")
	return s.progression.weapon_skills if s != null and s.progression != null else null


func book() -> SkillBook:
	var zzt := Time.get_ticks_usec()
	return _book


func slot() -> int:
	var zzt := Time.get_ticks_usec()
	return _slot


# ------------------------------------------------------------------ binding

## Binds (again) when the session's book or weapon model changed (a load swaps them). Returns the book.
func ensure(lv: Node) -> SkillBook:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:101")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:102")
	if s == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:104")
	var b := SkillBook.of(s)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:105")
	var sl := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:106")
	if b == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:108")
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
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:119")
	var ws := _ws(lv)
	# The New Journey settings player.skill_rate and player.perk_pace (JourneyKnobs puts them on the weapon model) hold for
	# every skill. Before the start is seeded: which tiers a start has open is a matter of the pace.
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:122")
	if ws != null and not (is_equal_approx(_book.rate_mult, ws.skill_rate) and is_equal_approx(_book.pace_mult, ws.perk_pace)):
		_book.configure({"skill_speed": ws.skill_rate, "perk_pace": ws.perk_pace})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:124")
	_book.skill_mult = SpellCraft.practice_mult(lv.get(&"session") as Object)      # magic.learning_speed
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:125")
	if not _book.is_seeded(_slot):
		seed_start(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:127")
	SkActs.of(lv)                       # the acts that answer to a key (docs/cloud/sk/ACTS.md)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:128")
	if ws != null and ws != _ws_bound:
		_ws_bound = ws
		ws.perk_gate = Callable(_book, &"legacy_allowed")
		ws.use_recorded.connect(_on_weapon_use)
	elif ws != null and not ws.perk_gate.is_valid():
		ws.perk_gate = Callable(_book, &"legacy_allowed")
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd ensure:134")
	return _book


func _bind_hooks(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	for old: Object in hooks:
		if old.has_method(&"unbind"):
			old.call(&"unbind")
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _bind_hooks:141")
	hooks.clear()
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _bind_hooks:142")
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
	var zzt := Time.get_ticks_usec()
	for h: Object in hooks:
		if String(h.get(&"ATTRIBUTE")) == attr_id:
			return h
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd hook:159")
	return null


# ------------------------------------------------------------------ (a) the start

const CRAFT_OF_ANYBODY := 40      # ItemLedger.join_player

## Seeds the slot once: the creator's attributes and skills, any levels an older save holds, then a focus point in
## each of the three strongest skills. Choices for tiers those levels open are left to the player (by the fire).
func seed_start(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:170")
	var b := _book
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:171")
	var opts := {"attrs": {}, "levels": {}, "focus": {}}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:172")
	var creator: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:173")
	if s != null and s.get(&"journey") is Dictionary:
		creator = (s.journey as Dictionary).get("creator", {}) if (s.journey as Dictionary).get("creator") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:175")
	var der: Dictionary = creator.get("derived", {}) if creator.get("derived") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:176")
	for k: Variant in (der.get("attributes", {}) as Dictionary):
		var to := String(CREATOR_ATTR.get(String(k), ""))
		if to != "":
			opts["attrs"][to] = clampi(1 + int(floor((float(der["attributes"][k]) - 20.0) / 20.0)), 1, 4)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:180")
	for k: Variant in (der.get("skills", {}) as Dictionary):
		var to := String(CREATOR_SKILL.get(String(k), ""))
		if to != "":
			opts["levels"][to] = maxi(int(opts["levels"].get(to, 0)), int(der["skills"][k]))
	# An older save's (or the creator's seeded) weapon levels: the same number carries over.
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:185")
	var ws := _ws(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:186")
	if ws != null and ws.has_slot(_slot):
		for fam: String in WeaponSkills.CANONICAL_FAMILIES:
			opts["levels"][fam] = maxi(int(opts["levels"].get(fam, 0)), int(ws.get_skill(_slot, fam).get("level", 0)))
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:189")
	var led: ItemLedger = ValleyEconomyBinding.of(lv).ledger() if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:190")
	if led != null:
		# The hand every body starts with (ItemLedger: craft 40) is not a smith's: it made each hero a smith before anything else.
		# Only what was practised beyond it (an older save) carries over; a life that was a smith's says so itself above.
		var craft := int(TradeSkills.level_of(led, _slot, "craft"))
		if craft > CRAFT_OF_ANYBODY:
			opts["levels"]["smithing"] = maxi(int(opts["levels"].get("smithing", 0)), craft)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:196")
	var ranked: Array = (opts["levels"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:197")
	ranked.sort_custom(func(x: Variant, y: Variant) -> bool:
		var lx := int(opts["levels"][x])
		var ly := int(opts["levels"][y])
		return lx > ly or (lx == ly and String(x) < String(y)))
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:201")
	for i in mini(3, ranked.size()):
		if int(opts["levels"][ranked[i]]) > 0:
			opts["focus"][String(ranked[i])] = 1
	# A taken-over person (journey.adopt_person) comes with a life already lived: their trade's tree (rule P8 archetype).
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:205")
	if s != null and s.get(&"journey") is Dictionary and int((s.journey as Dictionary).get("adopt_person", 0)) > 0:
		var arch := takeover_archetype(b, str(s.journey).to_lower())
		var tree := b.npc_tree(arch, int(b.rules.get("takeover_level", 60)), int(s.journey["adopt_person"]))
		for k: Variant in (tree["levels"] as Dictionary):
			opts["levels"][String(k)] = maxi(int(opts["levels"].get(String(k), 0)), int(tree["levels"][k]))
		opts["takeover"] = arch
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:211")
	b.seed_slot(_slot, opts)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:212")
	if opts.has("takeover"):
		var tree2 := b.npc_tree(String(opts["takeover"]), int(b.rules.get("takeover_level", 60)), int(s.journey["adopt_person"]))
		for pid_v: Variant in tree2["perks"]:
			var pp: Dictionary = b.perks.get(String(pid_v), {})
			if not pp.is_empty():
				b.choose(_slot, String(pp["skill"]), int(pp["tier"]), String(pid_v))
	# An older save's weapon perks were earned: keep them as the tree's choice at those tiers.
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:219")
	if ws != null and ws.has_slot(_slot):
		for fam: String in WeaponSkills.CANONICAL_FAMILIES:
			for pid_v: Variant in (ws.get_skill(_slot, fam).get("unlocked_perks", []) as Array):
				var tp := b.perk_for_legacy(String(pid_v))
				if tp != "":
					b.choose(_slot, String(b.perks[tp]["skill"]), int(b.perks[tp]["tier"]), tp)
	# A start comes with its trees grown: a tier its starting levels already opened is chosen (side a, the plain way
	# of that background), so the first night asks nothing (audit 1 item 7: no new system in the first hour that the
	# player did not seek). A teacher unlearns any of them later.
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:228")
	for p: Dictionary in b.pending(_slot):
		b.choose(_slot, String(p["skill"]), int(p["tier"]), "a")
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd seed_start:230")
	b.mark_seeded(_slot)


## A take-over's archetype: the first word of rules `takeover_roles` ([[word, archetype], ...]) found in their journey.
static func takeover_archetype(b: SkillBook, text: String) -> String:
	var zzt := Time.get_ticks_usec()
	for row_v: Variant in b.rules.get("takeover_roles", []):
		var row: Array = row_v
		if text.contains(String(row[0])):
			return String(row[1])
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd takeover_archetype:239")
	return String(b.rules.get("takeover_default", "warrior"))


# ------------------------------------------------------------------ (b) learning by doing

func _on_weapon_use(player_slot: int, family: String, result: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if _book == null or player_slot != _slot:
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_weapon_use:247")
	var src := "weapon_hit:" + family
	# The weapon model's XP carries player.skill_rate already, and the book applies it itself: once is what was asked for.
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_weapon_use:249")
	var won := float(result.get("xp_gained", 0)) / maxf(_ws_bound.skill_rate if _ws_bound != null else 1.0, 0.01)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_weapon_use:250")
	if _book.sources.has(src):
		_book.use(_slot, src, won)
	elif _book.skills.has(family):
		_book.practise(_slot, family, won, "weapon_hit")


## The weapon in hand's tree keys folded into WeaponSkills' felt numbers, bounded by WeaponSkills.FELT_CAPS.
static func weapon_felt(b: SkillBook, player_slot: int, mods: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if b == null or mods.is_empty():
		return mods
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:260")
	var fam := String(mods.get("family", ""))
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:261")
	if fam == "" or not b.skills.has(fam):
		return mods
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:263")
	var out := mods.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:264")
	var caps := WeaponSkills.FELT_CAPS
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:265")
	out["stamina_mult"] = snappedf(clampf(float(mods.get("stamina_mult", 1.0)) * b.fx(player_slot, fam + ".stamina_mult"), float(caps["stamina_mult_min"]), 1.0), 0.0001)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:266")
	out["poise_mult"] = snappedf(clampf(float(mods.get("poise_mult", 1.0)) * b.fx(player_slot, fam + ".poise_mult"), 1.0, float(caps["poise_mult_max"])), 0.0001)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:267")
	out["pierce_add"] = snappedf(clampf(float(mods.get("pierce_add", 0.0)) + b.fx(player_slot, fam + ".pierce_add"), 0.0, float(caps["pierce_add_max"])), 0.0001)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:268")
	out["reach_add_m"] = snappedf(clampf(float(mods.get("reach_add_m", 0.0)) + b.fx(player_slot, fam + ".reach_add_m"), 0.0, float(caps["reach_add_max_m"])), 0.0001)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:269")
	out["draw_mult"] = snappedf(clampf(float(mods.get("draw_mult", 1.0)) * b.fx(player_slot, fam + ".draw_mult"), 1.0, float(caps["draw_mult_max"])), 0.0001)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:270")
	out["tree_level"] = b.level(player_slot, fam)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd weapon_felt:271")
	return out


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(_lv: Node, _pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	return []


func interact_prompt(_lv: Node, _t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return ""


func use_interact_target(_lv: Node, _t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return false


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_clock += dt
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd on_valley_tick:290")
	_since_toast += dt
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd on_valley_tick:291")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd on_valley_tick:292")
	if _acc >= TICK_S:
		_acc = 0.0
		if ensure(lv) == null:
			return
		for h: Object in hooks:
			if h.has_method(&"tick"):
				h.call(&"tick", lv, TICK_S)
		_watch_rest(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd on_valley_tick:300")
	_pump_toasts(lv)


# ------------------------------------------------------------------ (d) the world tells you, once and quietly

func _skill_word(skill_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var w := _book.word("skills", skill_id, "work")
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _skill_word:307")
	return w if w != "" else _book.word("skills", skill_id).to_lower()


func _on_rose(player_slot: int, skill_id: String, lvl: int) -> void:
	var zzt := Time.get_ticks_usec()
	if player_slot != _slot:
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_rose:313")
	if (lvl == 1 or lvl % LEVEL_TELL_EVERY == 0) and lvl % _book.tier_step() != 0:
		_queue_toast(skill_id, "level", _book.line("rose") % [_skill_word(skill_id), lvl])
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_rose:315")
	if lvl >= _book.limit(_slot, skill_id) and not _limit_told.get(skill_id, false):
		_limit_told[skill_id] = true
		var a := _book.attribute_of(skill_id)
		_queue_toast(skill_id, "limit", _book.line("at_limit") % [_skill_word(skill_id), _book.word("attributes", a).to_lower(), _book.word("attributes", a).to_lower()])


func _on_tier(player_slot: int, skill_id: String, tier: int) -> void:
	var zzt := Time.get_ticks_usec()
	if player_slot == _slot:
		_queue_toast(skill_id, "tier", _book.line("tier") % [_skill_word(skill_id), tier * _book.tier_step()])


func _on_points(player_slot: int, kind: String, count: int) -> void:
	var zzt := Time.get_ticks_usec()
	if player_slot != _slot or count <= 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_points:329")
	var what := ScreenWords.w("valley.skill_book_life.focus", {"count": count}) if kind == "focus" else ScreenWords.w("valley.skill_book_life.attribute", {"count": count})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_points:330")
	_queue_toast("points", "points", _book.line("points") % what)


func _on_chosen(player_slot: int, _skill_id: String, _tier: int, perk_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if player_slot == _slot:
		_limit_told.clear()
		last_card["chosen"] = perk_id


func _queue_toast(key: String, kind: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	for q: Dictionary in _queue:
		if String(q["key"]) == key and String(q["kind"]) == kind:
			q["text"] = text
			return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _queue_toast:344")
	_queue.append({"key": key, "kind": kind, "text": text, "at": _clock})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _queue_toast:345")
	while _queue.size() > TOAST_QUEUE_MAX:
		var drop := 0
		for i in _queue.size():
			if String(_queue[i]["kind"]) == "level":
				drop = i
				break
		_queue.remove_at(drop)


func _pump_toasts(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _queue.is_empty() or _since_toast < TOAST_GAP_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:357")
	while not _shown_at.is_empty() and _clock - _shown_at[0] > NOTICE_WINDOW_S:
		_shown_at.remove_at(0)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:359")
	if _shown_at.size() >= NOTICE_BUDGET:
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:361")
	var pick := 0
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:362")
	for i in _queue.size():
		if String(_queue[i]["kind"]) != "level":
			pick = i
			break
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:366")
	if _clock - float(_queue[pick]["at"]) < TOAST_HOLD_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:368")
	var q: Dictionary = _queue[pick]
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:369")
	_queue.remove_at(pick)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:370")
	_shown_at.append(_clock)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:371")
	_since_toast = 0.0
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:372")
	toast_log.append(String(q["text"]))
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:373")
	if toast_log.size() > TOAST_LOG_MAX:
		toast_log.remove_at(0)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:375")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _pump_toasts:376")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", String(q["text"]))


func pending_toasts() -> int:
	var zzt := Time.get_ticks_usec()
	return _queue.size()


# ------------------------------------------------------------------ choosing, by the fire

func _rest_count(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _rest_count:388")
	if s == null or s.surfaces == null:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _rest_count:390")
	return int(s.surfaces.player_state(_slot).get("rest_count", 0))


## After a night (any bed: the Flagon's room inside or out, a home, a camp) the card offers a waiting perk, once a night.
## The night last offered is kept in the book (saved), so a night slept in another scene (the Flagon's interior swaps
## the valley out) is still answered when the valley comes back.
func _watch_rest(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var rc := _rest_count(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _watch_rest:398")
	if rc < 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _watch_rest:400")
	var st := _book.state(_slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _watch_rest:401")
	if not st.has("offered_rest"):
		st["offered_rest"] = rc        # a fresh book or an older save: nights before now were not ours to answer
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _watch_rest:404")
	if rc <= int(st["offered_rest"]) or card_open() or _modal_busy(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _watch_rest:406")
	st["offered_rest"] = rc
	# Only a waiting perk opens the card by itself; free points are offered after the perks in the same card (and on
	# the skill screen), so a night with only points to spend stays quiet and nothing holds the player's keys.
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _watch_rest:409")
	if not _book.pending(_slot).is_empty():
		open_choice_card(lv)


## True while another card or panel holds the player (the choice waits for a quiet moment).
func _modal_busy(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _modal_busy:416")
	var c: Variant = (orch as Object).get(&"interaction_card") if orch != null else null
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _modal_busy:417")
	return c != null and is_instance_valid(c) and bool((c as Object).call(&"is_open"))


func open_choice_card(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd open_choice_card:422")
	if ensure(lv) == null or not _has_choices():
		return false
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd open_choice_card:424")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "SkillChoiceCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd open_choice_card:430")
	_card.bind(lv.get(&"hud_orchestrator"), _slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd open_choice_card:431")
	_present(lv, {})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd open_choice_card:432")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd open_choice_card:434")
	return true


func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and not last_card.is_empty() and bool(last_card.get("open", false))


func _has_choices() -> bool:
	var zzt := Time.get_ticks_usec()
	var pts := _book.free_points(_slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _has_choices:443")
	return not _book.pending(_slot).is_empty() or int(pts["focus"]) > 0 or int(pts["attr"]) > 0


## The skills most practised (by XP earned in play), best first, at most `n`.
func practised_skills(n: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var pr: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd practised_skills:449")
	for s: String in _book.skill_order:
		var x := _book.xp(_slot, s)
		if x > 0.0:
			pr[s] = x
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd practised_skills:453")
	var ks: Array = pr.keys()
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd practised_skills:454")
	ks.sort_custom(func(x: Variant, y: Variant) -> bool: return float(pr[x]) > float(pr[y]) or (float(pr[x]) == float(pr[y]) and String(x) < String(y)))
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd practised_skills:455")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd practised_skills:456")
	for k: Variant in ks.slice(0, n):
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd practised_skills:458")
	return out


## Free points, by the fire: focus into the skills you practise most; strength into their attributes.
func _present_points(notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var pts := _book.free_points(_slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present_points:464")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present_points:465")
	var fmax := int(_book.rules.get("focus_max", 5))
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present_points:466")
	var amax := int(_book.rules.get("attr_max", 10))
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present_points:467")
	var top := practised_skills(4)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present_points:468")
	if int(pts["focus"]) > 0:
		for sk: String in top:
			var f := _book.focus(_slot, sk)
			choices.append({"id": "focus:" + sk, "text": ScreenWords.w("valley.skill_book_life.focus_on_of", {"book": _book.word("skills", sk), "f": int(f), "fmax": fmax}),
				"hint": ScreenWords.w("valley.skill_book_life.learn_it_faster_and_further_its", {"per_focus": mini(_book.level_cap(), _book.limit(_slot, sk) + int(_book.rules.get("limit", {}).get("per_focus", 30)))}),
				"enabled": f < fmax})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present_points:474")
	if int(pts["attr"]) > 0:
		var seen := {}
		for sk: String in top:
			var a := _book.attribute_of(sk)
			if seen.has(a):
				continue
			seen[a] = true
			choices.append({"id": "attr:" + a, "text": ScreenWords.w("valley.skill_book_life.grow_in", {"book": _book.word("attributes", a), "book2": int(_book.attr(_slot, a))}),
				"hint": _book.word("attributes", a, "doc"), "enabled": _book.attr(_slot, a) < amax})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present_points:483")
	choices.append({"id": "later", "text": ScreenWords.w("valley.skill_book_life.decide_later"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present_points:484")
	last_card = {"open": true, "points": true, "focus": int(pts["focus"]), "attr": int(pts["attr"])}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present_points:485")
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
	var zzt := Time.get_ticks_usec()
	var pend := _book.pending(_slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present:499")
	if pend.is_empty():
		var pts := _book.free_points(_slot)
		if (int(pts["focus"]) > 0 or int(pts["attr"]) > 0) and not practised_skills(1).is_empty():
			_present_points(notice)
			return
		last_card = {"open": false}
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present:507")
	var p: Dictionary = pend[0]
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present:508")
	var sk := String(p["skill"])
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present:509")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present:510")
	for side: String in ["a", "b"]:
		var pid := String(p[side])
		choices.append({"id": "perk:" + pid, "text": _book.word("perks", pid), "hint": _book.word("perks", pid, "doc"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present:513")
	choices.append({"id": "later", "text": ScreenWords.w("valley.skill_book_life.decide_later"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present:514")
	last_card = {"open": true, "skill": sk, "tier": int(p["tier"]), "a": String(p["a"]), "b": String(p["b"]), "waiting": pend.size()}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _present:515")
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
	var zzt := Time.get_ticks_usec()
	_on_card_choice(choice_id)


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if _book == null or _card == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_choice:538")
	if choice_id.begins_with("focus:") or choice_id.begins_with("attr:"):
		var what := choice_id.get_slice(":", 1)
		var r := _book.add_focus(_slot, what) if choice_id.begins_with("focus:") else _book.raise_attribute(_slot, what)
		var nm := _book.word("skills", what) if choice_id.begins_with("focus:") else _book.word("attributes", what)
		_present(_lv, {"title": nm, "text": _book.line("chosen") % nm} if bool(r.get("ok", false)) else {})
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_choice:544")
	if not choice_id.begins_with("perk:"):
		last_card = {"open": false}
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_choice:548")
	var pid := choice_id.trim_prefix("perk:")
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_choice:549")
	var p: Dictionary = _book.perks.get(pid, {})
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_choice:550")
	if p.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_choice:552")
	var res := _book.choose(_slot, String(p["skill"]), int(p["tier"]), pid)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_choice:553")
	var notice := {}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_choice:554")
	if bool(res.get("ok", false)):
		notice = {"title": _book.word("perks", pid), "text": _book.line("chosen") % _book.word("perks", pid)}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_choice:556")
	_present(_lv, notice)


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	last_card["open"] = false
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd _on_card_dismissed:561")
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ the drill-master retrains (a teacher's unpicking)

## Choices the drill-master's card adds: set aside the highest chosen tier of each weapon skill, for a price and a
## day of practice. ids "sk:unpick:<skill>:<tier>".
static func trainer_choices(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var me := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choices:571")
	if me == null or me.ensure(lv) == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choices:573")
	var b := me.book()
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choices:574")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choices:575")
	var coin := int(s.surfaces.coin_of(me.slot())) if s != null and s.surfaces != null else 0
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choices:576")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choices:577")
	var bl := ValleySkillLessons.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choices:578")
	var day_free := bl == null or bool(bl.bound_check(me.slot(), "lesson")["ok"])
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choices:579")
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
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choices:594")
	return out


static func _no_pay_line(price: int) -> String:
	var zzt := Time.get_ticks_usec()
	return ScreenWords.w("valley.skill_book_life.unlearning_is_copper_and_your", {"price": price})


## The drill-master's answer to an "sk:" choice: {title, text} for the card's notice.
func trainer_choice(lv: Node, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var parts := choice_id.split(":")
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:604")
	if parts.size() != 4 or parts[1] != "unpick" or ensure(lv) == null:
		return {"title": ScreenWords.w("valley.skills_life.not_now"), "text": ScreenWords.w("valley.skills_life.he_shakes_his_head")}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:606")
	var skill := parts[2]
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:607")
	var tier := int(parts[3])
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:608")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:609")
	var price := _book.unpick_price(tier)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:610")
	if s == null or s.surfaces == null or int(s.surfaces.coin_of(_slot)) < price:
		return {"title": ScreenWords.w("valley.skills_life.no_pay_no_lesson"), "text": _no_pay_line(price)}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:612")
	var bl := ValleySkillLessons.of(s)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:613")
	if not bool(bl.bound_check(_slot, "lesson")["ok"]):
		return {"title": ScreenWords.w("valley.skill_book_life.enough_for_today"), "text": bl.refusal_line(_slot, "lesson")}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:615")
	var was := _book.chosen(_slot, skill, tier)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:616")
	var res := _book.retrain(_slot, skill, tier)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:617")
	if not bool(res.get("ok", false)):
		return {"title": ScreenWords.w("valley.skills_life.not_now"), "text": ScreenWords.w("valley.skill_book_life.there_is_nothing_there_to")}
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:619")
	s.surfaces.credit_coin(_slot, -price)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:620")
	if s.purse != null:
		s.purse.reconcile(_slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:622")
	bl.bound_take(_slot, "lesson", ValleySkillLessons.UNPICK_MINUTES)
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:623")
	last_card["unpicked"] = was
	zzt = LoadTrace.zz(zzt, "valley_skill_book_life.gd trainer_choice:624")
	return {"title": ScreenWords.w("valley.skill_book_life.old_habits"), "text": ScreenWords.w("valley.skill_book_life.a_long_day_of_drills_is_gone", {"book": _book.word("perks", was)})}
