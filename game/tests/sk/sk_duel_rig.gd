extends RefCounted
## Cloud SK magic, the balance bench's ground (docs/cloud/sk/MAGIC_CURVES.md): a flat field with the game's own fighters
## on both sides. Nothing of the damage is modelled here. The hero is LivingValley's (its _tick_live_combat, melee swing,
## staff bolt, touch and written casts, parry window, hit-stop, riposte), minus the valley: no world, no HUD, no people,
## no camera. The foes are ValleyCombatEncounters' (the road's kits and brains, the wolf pack, FoeCaster) and
## DungeonBestiary's skeletons on a flat hall. Coin, lessons, ink, Will, skill levels and perks are the session's own
## (SpellCraft, ItemLedger, SkillBook, ValleySpellCaster). What is assumed is how the hero is played (`Bot`), what an hour
## of play brings (INCOME_CP, bots.json) and what he buys with it (BUILDS): all in this file, all told in the document.
##
## One fight at a time, one step a physics tick (1/60 s). Draws: RealmRng STREAM_SYS_DIAG keyed by seed, tick and use.

const DT := 1.0 / 60.0
const AT := Vector3(400.0, 0.0, 400.0)        # far from the town: no law, no yard
const HALL := 384                             # voxels a side of the skeletons' hall (24 m)
const SLOT := 0


# ------------------------------------------------------------------------------------------------ who fights

## Coin an hour of play brings, the same for both paths: a forge shift a game day (18 cp in 72 min) and one road fight an
## hour with three outlaws (LootBody: a purse of 4 to 26 cp each), their gear left where it fell.
const INCOME_CP := 60

## hours: what of bots.json `paths` he lives, with `main` in the place of the path's first skill. start: his weapon and
## clothes on the first morning (data of the discipline). buys: in order; what he cannot pay for he saves for, what his
## skill does not open yet he passes over until it does. A buy is [kind, id] or ["write", school, shape].
## spells (casters): rules in order, the first that holds is cast (see Bot._rule_holds).
const FIGHTER_BUYS: Array = [["gear", "arm.cap", "con.plate"], ["gear", "arm.bracers"], ["gear", "arm.mail_shirt"], ["gear", "arm.greaves"], ["gear", "arm.open_helm"]]
const MAGE_ARMOUR: Array = [["gear", "arm.gambeson"], ["gear", "arm.bracers"], ["gear", "arm.cap"], ["gear", "arm.jerkin"]]

const BUILDS := {
	"sword": {"side": "fighter", "path": "warrior", "main": "blade", "weapon": ["arming_sword", "steel", "heater_shield"], "buys": FIGHTER_BUYS},
	"axe": {"side": "fighter", "path": "warrior", "main": "heavy", "weapon": ["great_dane_axe", "steel", ""], "buys": FIGHTER_BUYS},
	"spear": {"side": "fighter", "path": "warrior", "main": "polearm", "weapon": ["ash_spear", "steel", ""], "buys": FIGHTER_BUYS},
	"mace": {"side": "fighter", "path": "warrior", "main": "heavy", "weapon": ["flanged_mace", "steel", "heater_shield"], "buys": FIGHTER_BUYS},
	"dagger": {"side": "fighter", "path": "warrior", "main": "short", "weapon": ["rondel_dagger", "steel", ""], "buys": FIGHTER_BUYS},
	"flame": {"side": "caster", "path": "mage", "main": "elements", "buys": [["forms", "cone"], ["write", "heat", "cone"], ["forms", "rune"], ["write", "heat", "rune"], ["forms", "wave"], ["write", "heat", "wave"]],
		"spells": [["heat", "rune", "far 5", "none_laid"], ["heat", "cone", "near 3.6", "crowd 2"], ["heat", "wave", "crowd 2", "far 3"], ["heat", "bolt"]]},
	"frost": {"side": "caster", "path": "mage", "main": "elements", "buys": [["schools", "cold"], ["write", "cold", "bolt"], ["forms", "cone"], ["write", "cold", "cone"], ["forms", "wave"], ["write", "cold", "wave"]],
		"spells": [["cold", "cone", "near 3.6", "has wet"], ["cold", "bolt", "has wet"], ["water", "bolt", "not wet", "not frozen", "sound"], ["cold", "cone", "near 3.6", "crowd 2"], ["cold", "bolt"], ["heat", "bolt"]]},
	"storm": {"side": "caster", "path": "mage", "main": "elements", "buys": [["forms", "cone"], ["write", "charge", "cone"], ["forms", "wave"], ["write", "charge", "wave"], ["forms", "aura"], ["write", "charge", "aura"]],
		"spells": [["charge", "aura", "near 4", "crowd 2", "no_aura"], ["charge", "cone", "near 3.6", "crowd 2"], ["water", "bolt", "not wet", "crowd 2"], ["charge", "bolt"]]},
	"tide": {"side": "caster", "path": "mage", "main": "mysteries", "buys": [["forms", "cone"], ["write", "water", "cone"], ["forms", "wave"], ["write", "water", "wave"], ["forms", "ward"], ["write", "water", "ward"]],
		"spells": [["water", "cone", "near 3.0", "not wet"], ["water", "bolt", "not wet"], ["charge", "bolt"]]},
	"stone": {"side": "caster", "path": "mage", "main": "mysteries", "buys": [["schools", "earth"], ["write", "earth", "bolt"], ["forms", "ward"], ["write", "earth", "ward"], ["forms", "cone"], ["write", "earth", "cone"]],
		"spells": [["earth", "ward", "shot_at", "none_laid"], ["earth", "cone", "near 3.6", "crowd 2"], ["earth", "bolt"], ["heat", "bolt"]]},
	"rot": {"side": "caster", "path": "mage", "main": "mysteries", "buys": [["schools", "rot"], ["write", "rot", "bolt"], ["forms", "cone"], ["write", "rot", "cone"], ["forms", "wave"], ["write", "rot", "wave"]],
		"spells": [["rot", "cone", "near 3.6", "crowd 2", "not rotted", "well"], ["rot", "bolt", "not rotted", "sound", "well"], ["heat", "bolt"]]},
	"sanctity": {"side": "caster", "path": "mage", "main": "mysteries", "buys": [["schools", "sanctity"], ["write", "sanctity", "touch"], ["write", "sanctity", "bolt"], ["forms", "ward"], ["forms", "aura"], ["write", "sanctity", "aura"]],
		"spells": [["sanctity", "aura", "hurt 40", "no_aura"], ["sanctity", "touch", "hurt 30", "alone 3"], ["sanctity", "bolt", "dead"], ["heat", "bolt"]]},
}
## What the walked valley's own hooks let a skill learn in a game day (72 minutes of play), raw: sixty casts of 4
## (sk_hooks_lore CAST_DAY_CAP), two steps of the weapon's level (WeaponSkills LIVE_DAY_MAX_STEPS). bots.json's hours know
## no such bound; `live_caps` puts it on them.
const LIVE_DAY_H := 1.2
const LIVE_CASTS_RAW := 240.0
var live_caps := false

const FIGHTERS: Array[String] = ["sword", "axe", "spear", "mace"]      # (the dagger's own trick, the stab in the back, is not in the bot)
const CASTERS: Array[String] = ["flame", "frost", "storm", "tide", "stone", "rot", "sanctity"]

## Who stands against him. road: fighter_kits rows (surfacing/wild_encounters.json), in the road's own order.
const FIGHTS := {
	"one": {"road": ["bandit_skirmisher"]},
	"three": {"road": ["bandit_skirmisher", "bandit_cleaver", "bandit_skirmisher"]},
	"wolves": {"wolves": true},
	"mail": {"road": ["bandit_cleaver"]},
	"bones": {"bones": 2},
	"caster": {"road": ["outlaw_caster"]},
	"day": {"chain": ["one", "wolves", "three"]},      # three fights, PAUSE_S between, nothing eaten or bound
}
const FIGHT_IDS: Array[String] = ["one", "three", "wolves", "mail", "bones", "caster", "day"]
const PAUSE_S := 30.0
const TIMEOUT_S := 120.0


# ------------------------------------------------------------------------------------------------ the valley, bare

class QuietDeeds extends ValleyDeedsPresenter:
	func on_combat_hit(_hit: Dictionary) -> void:
		pass


class Arena extends LivingValley:
	var bones: DungeonBestiary = null
	var step := Callable()

	func _ready() -> void:
		pass

	func _process(_dt: float) -> void:
		pass

	func _physics_process(dt: float) -> void:
		if step.is_valid():
			step.call(dt)

	func _exit_tree() -> void:
		pass

	func _dungeon_foes() -> DungeonBestiary:
		return bones if _in_dungeon else null

	func _plan_defeat() -> void:
		pass

	func _wake_from_defeat() -> void:
		pass

	func card_hold() -> bool:
		return false


## The hero's body as it is, posed every third tick while he neither swings nor guards (its pose decides nothing then).
class Hero extends RigActor:
	var _late := 0.0
	var _skip := 0

	func _animate(dt: float) -> void:
		_late += dt
		_skip = (_skip + 1) % 3
		if _skip != 0 and not fsm.is_attack() and fsm.state != ActionFSM.State.BLOCK:
			return
		super(_late)
		_late = 0.0


var tree: SceneTree
var lv: Arena
var ce: ValleyCombatEncounters
var hero: RigActor
var session: ValleySession
var craft: SpellCraft
var book: SkillBook
var ws: WeaponSkills
var bots: Dictionary
var walls: Array[StaticBody3D] = []
var build_id := ""
var purse := {"earned": 0, "spent": 0, "lessons_min": 0, "bought": []}

var cost: Array[int] = [0, 0, 0, 0, 0]         # microseconds: the bot, the hero's body, the fight, the spells; ticks

var binding := ""                              # a school bound to the fighter's weapon, fresh at the first blow of each `fight` (SpellBinding)
var hear := false                              # tell every blow (a job's `hear=1`)

signal _over


func setup(p_tree: SceneTree, fast := 100.0) -> String:
	tree = p_tree
	# As fast as the box allows, the step still 1/60 s.
	Engine.physics_ticks_per_second = int(60.0 * fast)
	Engine.max_physics_steps_per_frame = maxi(8, int(fast))
	Engine.time_scale = fast
	bots = DataPacks.load_json("progression/skill_trees/bots.json")
	var c := CreatorRules.default_creator()
	c["discipline"] = "staff"
	session = ValleySession.new()
	var bo := session.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 2, "creator": CreatorRules.finalize(c), "player_slots": [SLOT]})
	if not bool(bo.get("ok", false)):
		return String(bo.get("error", "boot"))
	lv = Arena.new()
	lv.session = session
	lv.local_slot = SLOT
	lv.valley_seed = 1
	tree.root.add_child(lv)
	lv.deeds_presenter = QuietDeeds.new()
	lv.add_child(lv.deeds_presenter)
	_slab(Vector3(AT.x, -0.5, AT.z), Vector3(400.0, 1.0, 400.0))
	for k in 4:
		var w := _slab(AT + Vector3([11.6, -11.6, 0.0, 0.0][k], -20.0, [0.0, 0.0, 11.6, -11.6][k]), Vector3(0.4 if k < 2 else 23.6, 4.0, 23.6 if k < 2 else 0.4))
		walls.append(w)
	lv.player_projectiles_root = Node3D.new()
	lv.add_child(lv.player_projectiles_root)
	lv.combat_sys = CombatSys.new(1)
	ce = ValleyCombatEncounters.new()
	ce.set_process(false)
	lv.add_child(ce)
	lv.combat_encounters = ce
	ce.build_encounters(null, 1, false)
	ce.combat_hit.connect(lv._on_combat_hit)
	ce.combat_hit.connect(_heard)
	ce.enemy_attack_resolved.connect(_felt)
	ce.parry_triggered.connect(lv._on_parry_triggered)
	ce.enemy_attack_resolved.connect(lv._on_enemy_attack_resolved)
	for f: Dictionary in ce._fighters + ce._dummies:
		var n: Variant = f.get("actor", f.get("node", null))
		if n is Node and is_instance_valid(n):
			(n as Node).queue_free()
	ce._fighters.clear()
	ce._dummies.clear()
	ce._stags.clear()
	ce._recruits.clear()
	_clear_wolves()
	ce._targets_by_id.clear()
	var mat := StandardMaterial3D.new()
	hero = Hero.new()
	hero.actor_id = 1001
	hero.position = AT + Vector3(0.0, 0.1, 0.0)
	lv.add_child(hero)
	hero.setup(RigParts.villager(), RigWorld.style(&"default"), mat, mat, &"", 1001)
	hero.slot = SLOT
	hero.standalone = false
	hero.between_ticks = false
	lv.player_actor = hero
	lv.weapon_loadout = WeaponLoadoutController.new(SLOT)
	lv.valley_gear = ValleyGear.new()
	lv.valley_gear.set_process(false)
	lv.add_child(lv.valley_gear)
	lv.valley_gear.bind(lv, SLOT)
	lv.combat_feedback_vfx = CombatFeedbackVfx.new()
	lv.add_child(lv.combat_feedback_vfx)
	craft = SpellCraft.of(session)
	book = SkillBook.of(session)
	ws = session.progression.weapon_skills
	ws.perk_gate = book.legacy_allowed
	lv._valley_spells().set_process(false)
	lv._valley_spells().set_physics_process(false)
	lv.bones = _hall()
	await tree.physics_frame
	await tree.physics_frame
	lv.step = _step
	return ""


func close() -> void:
	lv.step = Callable()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	lv.free()


func _slab(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	b.add_child(cs)
	b.position = at
	lv.add_child(b)
	return b


## Skeletons on a flat floor, as the Sunken Vault seats its own (VaultFight): the barrow's bestiary unchanged.
func _hall() -> DungeonBestiary:
	var vol := VoxelVolume.new()
	vol.create(Vector3i(HALL, 48, HALL))
	vol.fill_box(Vector3i.ZERO, Vector3i(HALL - 1, 1, HALL - 1), 1)
	var reach := {}
	for x in range(8, HALL - 8):
		for z in range(8, HALL - 8):
			reach[Vector3i(x, 2, z)] = true
	var b := DungeonBestiary.new()
	lv.add_child(b)
	b.setup({"volume": vol, "origin": Vector3i.ZERO, "entrance_pos": Vector3i(8, 2, 8),
		"rooms": {&"hall": {"lo": Vector3i.ZERO, "hi": Vector3i(HALL - 1, 40, HALL - 1), "floor_y": 2, "kind": "hero_room"}}},
		reach, 4001, AT, Vector3(-HALL * 0.5, -2.0, -HALL * 0.5), false, [{"species": "skeleton", "count": [3, 3], "where": "hero_room", "matter": ""}])
	b.combat_hit.connect(_heard)
	b.enemy_attack_resolved.connect(_felt)
	return b


func _heard(h: Dictionary) -> void:
	if hear:
		print("  %5.2f he strikes %s with %s for %.1f of %.1f, %.0f left%s%s%s" % [_t, h.get("target_id"), h.get("source"), h.get("damage"), h.get("raw_damage", 0.0), h.get("hp"),
			" head" if bool(h.get("is_headshot", false)) else "", " blocked" if bool(h.get("blocked", false)) else "", " REELS" if bool(h.get("staggered", false)) else ""])


func _felt(e: Dictionary) -> void:
	if hear:
		print("  %5.2f %s at him: %s, %.1f; %.0f left" % [_t, e.get("attacker_id"), e.get("result"), e.get("hp_lost", e.get("damage_applied", 0.0)), hero.hp])


# ------------------------------------------------------------------------------------------------ an hour of a life

## The build as it stands after `hours` of play: levels and perks from bots.json (test_sk_bots' own way of spending),
## coin earned and spent through the ledger, SpellCraft's lessons and ink.
func become(id: String, hours: float) -> Dictionary:
	build_id = id
	var b: Dictionary = BUILDS[id]
	_grow(b, hours)
	_outfit(b, hours)
	hero.skill_mods = {}
	hero.athletic_mods = {"sprint_mult": book.fx(SLOT, "athletics.sprint_mult"), "wind_mult": book.fx(SLOT, "athletics.wind_mult")}
	if b.side == "fighter":
		var key := String(lv.weapon_loadout.get_active_loadout().get("weapon_id", ""))
		hero.skill_mods = ValleySkillBookLife.weapon_felt(book, SLOT, ws.felt_combat_mods(SLOT, key))
	return {"level": book.level(SLOT, String(b.main)), "perks": book.chosen_perks(SLOT).size(), "char": book.char_level(SLOT),
		"earned": purse.earned, "spent": purse.spent, "lessons_min": purse.lessons_min, "bought": purse.bought.duplicate(),
		"will": float(lv._valley_spells().will_of(hero.actor_id).max), "turned": hero.armour_turn.call(&"torso", "cut")}


func _grow(b: Dictionary, hours: float) -> void:
	var caster: bool = b.side == "caster"
	book.unregister_slot(SLOT)
	book.register_slot(SLOT)
	var main := String(b.main)
	var start := {"elements": 10, "mysteries": 10} if caster else {main: 15, "athletics": 5}
	var foc := {}
	for s: String in start:
		foc[s] = 1
	book.seed_slot(SLOT, {"levels": start, "focus": foc})
	var path: Dictionary = bots.paths[b.path]
	var plan: Dictionary = (path.hours as Dictionary).duplicate()
	var first := String(plan.keys()[0])
	if main != first:                               # the same day, his own skill in the first place
		var other := float(plan.get(main, 0.0))
		plan[main] = plan[first]
		plan.erase(first)
		if other > 0.0:
			plan[first] = other
	var order: Array = plan.keys()
	order.sort_custom(func(x: Variant, y: Variant) -> bool: return float(plan[x]) > float(plan[y]))
	var played := 0.0
	var taught := {}
	while played < hours - 0.01:
		for q in int(ceil(float(plan[order[0]]) * 4.0)):
			for s: String in order:
				if q < int(round(float(plan[s]) * 4.0)) and played < hours - 0.01:
					var raw := float(bots.xp_per_hour.get(s, 0)) * 0.25
					if live_caps and (s in ["elements", "mysteries"] or s in WeaponSkills.CANONICAL_FAMILIES):
						var a_day := LIVE_CASTS_RAW if s in ["elements", "mysteries"] else 2.0 * WeaponSkills.xp_for_level_step(mini(99, book.level(SLOT, s)))
						raw = clampf(a_day * ceilf((played + 0.25) / LIVE_DAY_H) - float(taught.get(s, 0.0)), 0.0, raw)
						taught[s] = float(taught.get(s, 0.0)) + raw
					book.practise(SLOT, s, raw, "bot")
					played += 0.25
			_spend(order, path)
	ws.unregister_slot(SLOT)
	ws.register_slot(SLOT)
	for s: String in WeaponSkills.CANONICAL_FAMILIES:
		if book.level(SLOT, s) > 0:
			ws.seed_level(SLOT, s, mini(100, book.level(SLOT, s)))


func _spend(order: Array, path: Dictionary) -> void:
	for _i in 50:
		if int(book.free_points(SLOT)["focus"]) <= 0 or not order.any(func(s: String) -> bool: return bool(book.add_focus(SLOT, s)["ok"])):
			break
	for _i in 50:
		if int(book.free_points(SLOT)["attr"]) <= 0 or not (path.attrs as Array).any(func(a: String) -> bool: return bool(book.raise_attribute(SLOT, a)["ok"])):
			break
	for p: Dictionary in book.pending(SLOT):
		book.choose(SLOT, String(p["skill"]), int(p["tier"]), String(path.lean))


func _outfit(b: Dictionary, hours: float) -> void:
	var g := lv.valley_gear.gear
	var led := g.ledger
	for it: ItemModel in led.list_items(SLOT):
		led.remove_item(SLOT, it.item_id)
	var ctx := GearMaker.context(session, int(led.slot_state(SLOT).get("person_id", 0)))
	var dress := "man_at_arms" if b.side == "fighter" else "hedge_mage"
	var kit: Array = []
	for row: Variant in (StartGear.doc()["dress"] as Dictionary)[dress]:
		kit.append(StartGear._entry(row))
	StartGear.grant_into(led, SLOT, kit, ctx)
	var w: Array = b.get("weapon", ["spell_staff", "steel", ""])
	lv.action_equip_weapon_in_slot(1, String(w[0]), String(w[1]), String(w[2]))
	craft._slots.erase(SLOT)
	(craft._st(SLOT))["casts"] = 1000               # the first hour's hint has been given
	while not craft.bridge().spellbook_of(SLOT).is_empty():
		craft.bridge().forget_composed(SLOT, 0)
	var start_cp := int((CreatorRules.finalize(CreatorRules.default_creator())["derived"] as Dictionary)["coin_cp"])
	purse = {"earned": start_cp + int(hours * INCOME_CP), "spent": 0, "lessons_min": 0, "bought": []}
	session.surfaces.credit_coin(SLOT, int(purse.earned) - craft.coin(SLOT))
	var buys: Array = (b.buys as Array) + (MAGE_ARMOUR if b.side == "caster" else [])
	if hours > 0.0:                                  # (nobody has been to the table before the first fight)
		for buy: Array in buys:
			if _buy(buy, g, ctx) == "broke":
				break
	purse.spent = int(purse.earned) - craft.coin(SLOT)
	lv.valley_gear.sync(true)


func _buy(buy: Array, g: PlayerGear, ctx: Dictionary) -> String:
	var r := {}
	match String(buy[0]):
		"schools", "forms":
			# A school is taught by a person now, at a stranger's price, or what he regards him by who will not teach a stranger.
			var lesson: Dictionary = craft.row(String(buy[0]), String(buy[1]))
			r = craft.learn(SLOT, String(buy[0]), String(buy[1]), String(lesson.get("at", "")),
				craft.tutor_terms(SLOT, maxi(0, int(lesson.get("regard", 0)))) if String(lesson.get("at", "")) == "tutor" else {})
		"write":
			r = craft.write(SLOT, String(buy[1]), String(buy[2]))
		"gear":
			var c := ctx.duplicate()
			c["salt"] = 50 + (purse.bought as Array).size()
			var it := GearMaker.make(g.ledger.data, String(buy[1]), c, {})
			var price := GearCatalog.price_cp(it) if it != null else 0
			if it == null:
				r = {"ok": false, "reason": "unmade"}
			elif craft.coin(SLOT) < price:
				r = {"ok": false, "reason": "broke"}
			else:
				var iid := int(g.ledger.add_item(SLOT, it).get("item_id", 0))
				r = g.equip(iid)
				r["price_cp"] = price
				craft._pay(SLOT, price)
	if bool(r.get("ok", false)):
		purse.lessons_min = int(purse.lessons_min) + int(r.get("minutes", 0))
		(purse.bought as Array).append(" ".join(buy))
		return ""
	return String(r.get("reason", r.get("error", "no")))


# ------------------------------------------------------------------------------------------------ one fight

var bot: Bot = null
var _seed := 1
var _t := 0.0
var _fight := {}
var _foes: Array[Dictionary] = []
var _chain: Array = []
var _pause := 0.0                             # seconds until the next fight of a day
var _fought := 0.0                            # seconds with foes on the field
var _res := {}


## One fight to its end: {win, end, t, lost (health, of 100), will (share left), stam_low, casts {}, foes_left}.
func fight(fight_id: String, p_seed: int, style := {}) -> Dictionary:
	_seed = p_seed
	_chain = ((FIGHTS[fight_id] as Dictionary).get("chain", [fight_id]) as Array).duplicate()
	_pause = 0.0
	_t = 0.0
	_fought = 0.0
	ce.sim_time = 0.0
	ce._brain = CombatBrain.new(p_seed)
	ce.world_seed = p_seed
	_next()
	hero.rng.seed = p_seed
	hero.revive(AT + Vector3(0.0, 0.05, 0.0), 0.0)
	hero.vitals.reset()
	hero.velocity = Vector3.ZERO
	hero.knock = Vector3.ZERO
	hero._pending_knock = Vector3.ZERO
	hero._pending_react = []
	hero._hit_ids = {}
	hero._chain = 0
	hero._clock = 0.0
	hero._last_attack_clock = -10.0
	hero._block_t = 99.0
	hero._riposte = 0.0
	hero.sprint_ramp = 0.0
	hero.fsm.hitstop = 0.0
	hero.fsm.dodge_cd = 0.0
	hero.fsm.next_windup = 1.0
	hero.fsm._queued = []
	(hero as Hero)._skip = 0
	(hero as Hero)._late = 0.0
	lv._staff_charge_t = 0.0
	lv.weapon_loadout.reset_combo()
	hero.command(&"block", {"on": false})
	hero.command(&"move", {"dir": Vector3.ZERO})
	for it: ItemModel in lv.valley_gear.gear.ledger.list_items(SLOT):
		if it.condition.has("max_durability_hits"):
			it.condition["durability_hits"] = it.condition["max_durability_hits"]
			it.condition["state"] = "sound"
	var sp := lv._valley_spells()
	var w := sp.will_of(hero.actor_id)
	w["cur"] = w["max"]
	w["last_cast"] = -1e9
	w["hushed_until"] = -1e9
	sp.selection[SLOT] = 0
	(craft._st(SLOT))["rot_day"] = -1
	if binding != "":
		bind_weapon(binding)
	_res = {}
	bot = Bot.new(self, style)
	await _over
	return _res


## The table's work without its price: `school` in the weapon in his hand, full.
func bind_weapon(school: String) -> ItemModel:
	var it := SpellBinding.in_hand(craft, SLOT)
	craft.let_go(SLOT, String(SpellBinding.of_item(it).get("seal", "")))
	SpellBinding._write(craft, SLOT, it, {"school": school, "left": int(SpellBinding.rules().charges), "seal": craft.new_seal(SLOT, school)})
	return it


## The next fight of the chain takes the field.
func _next() -> void:
	_fight = FIGHTS[String(_chain.pop_front())]
	_clear()
	for w in walls:
		w.position.y = 2.0 if _fight.has("bones") else -20.0
	lv._in_dungeon = _fight.has("bones")
	_stand()


func _draw(use: int, n := 0) -> float:
	return RealmRng.draw_f01(_seed, 77, RealmRng.STREAM_SYS_DIAG, int(_t * 60.0), use * 64 + n)


func _stand() -> void:
	var a := _draw(1, _chain.size()) * TAU
	# A road fight breaks out over the toll, a few steps apart (the encounter's card); a pack is seen coming.
	var from := AT + Vector3(sin(a), 0.0, cos(a)) * ((13.0 if _fight.has("wolves") else 3.2) + 1.5 * _draw(2))
	_foes.clear()
	if _fight.has("road"):
		var kits: Dictionary = WildEncounterDirector.doc()["fighter_kits"]
		var ids: Array = _fight.road
		for i in ids.size():
			var brain := String(ids[i])
			var ang := TAU * float(i) / float(ids.size())
			var at := from + Vector3(cos(ang), 0.0, sin(ang)) * WildEncounters.BODY_SPACING_M * 1.5
			var spec: Dictionary = (kits[brain] as Dictionary).duplicate()
			spec.merge({"id": "duel_%d_%d" % [_seed, i], "display_name": brain, "kind": "bandit", "faction": "wild_highwaymen", "role": &"bandit",
				"gear_kit": &"outlaw", "hostile": true, "pos": at, "patrol_points": [at], "person_seed": _seed * 31 + i, "sex": &"m",
				"with_trail": false, "side": "b", "friendly": false, "brain_id": brain}, true)
			var f := ce.spawn_battle_fighter(spec)
			f["aggro"] = true
			f["state"] = "chase"
			f["loot_dropped"] = true
			if brain == "outlaw_caster":
				f["caster"] = FoeCaster.make(brain, _seed, _seed)
			_foes.append(f)
	elif _fight.has("wolves"):
		var pts: Array = []
		for i in 3:
			pts.append(from + Vector3(float(i) * 1.5 - 1.5, 0.0, 0.0))
		ce._build_wolf_pack({"center": from, "patrol_points": pts})
		_foes.assign(ce._wolves)
	else:
		var df := lv.bones
		df.sim_time = 0.0
		df._token_free_at = 0.0
		for i in df.occupants.size():
			var rec: Dictionary = df.occupants[i]
			_reset_bones(rec, i < int(_fight.bones))
			var at := AT + Vector3(sin(a), 0.0, cos(a)) * 7.0 + Vector3(cos(a), 0.0, -sin(a)) * (float(i) - 0.5) * 1.8
			rec.cell = Vector3(df.world_to_cell(at).round())
			rec.home = rec.cell
			(rec.ai as MonsterAI).cell_pos = rec.cell
			if bool(rec.alive):
				_foes.append(rec)


## (fight_log.gd _reset_occupant)
func _reset_bones(rec: Dictionary, mine: bool) -> void:
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp
	ai.state = &"idle"
	ai.telegraph_ticks_left = 0
	rec.alive = mine
	rec.awake = false
	rec.hold_t = 0.0
	rec.reel_t = 0.0
	rec.reel_kind = ""
	rec.poise = rec.max_poise
	rec.corpse_t = -1.0 if mine else 0.0
	rec.rise_at = -1.0
	rec.risen = false
	rec.bones_broken = false
	rec.rise_anim_t = -1.0
	rec.special = ""
	rec.hurt_by_slot = -1
	rec.attack_t = -1.0
	rec.events_seen = ai.events_log.size()


func _clear_wolves() -> void:
	for w: Dictionary in ce._wolves:
		var n: Variant = w.get("node", null)
		if n is Node and is_instance_valid(n) and (n as Node).get_parent() != null:
			(n as Node).queue_free()
		ce._targets_by_id.erase(String(w["id"]))
	ce._wolves.clear()


func _clear() -> void:
	for f: Dictionary in ce._fighters.duplicate():
		ce.remove_battle_fighter(String(f["id"]))
	ce._fighters.clear()
	_clear_wolves()
	ce._targets_by_id.clear()
	for rec: Dictionary in ce._enemy_arrows:
		if is_instance_valid(rec.node):
			(rec.node as Node).queue_free()
	ce._enemy_arrows.clear()
	ce._tokens_by_slot.clear()
	ce._wolf_tokens = ce._brain.new_token_pool("normal")
	for p: Node in lv.player_projectiles_root.get_children():
		p.queue_free()
	lv._active_projectiles.clear()
	var sf := SpellField.of(lv)
	for e: Dictionary in sf._st:
		SpellField._clear_fields(e.rec)
	sf._st.clear()
	sf._flights.clear()
	sf._auras.clear()
	craft.bridge()._runes.clear()
	craft.bridge()._wards.clear()
	sf._sync_walls([])
	lv.combat_feel = CombatFeelHooks.new().bind(lv, SLOT)
	lv.combat_sys = CombatSys.new(_seed)
	lv._downed_t = -1.0
	lv._hitstop_t = 0.0
	lv._last_swing_id_resolved = -1
	lv._staff_blow_id = -1
	lv._cast_press_id = -1


## The rows the hero sees, his foes only, with what they are at.
func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in lv._melee_foes().get_lock_on_candidates(SLOT, false):
		if bool(r.valid):
			out.append(r)
	return out


func _step(dt: float) -> void:
	if bot == null:
		return
	_t += dt
	if _pause <= 0.0:
		_fought += dt
	var u: Array[int] = [Time.get_ticks_usec()]
	bot.play(dt)
	u.append(Time.get_ticks_usec())
	hero.tick(dt)
	u.append(Time.get_ticks_usec())
	lv._tick_live_combat(dt)
	u.append(Time.get_ticks_usec())
	SpellField.of(lv).tick(dt)
	lv._valley_spells()._regen_will(dt)
	u.append(Time.get_ticks_usec())
	for i in 4:
		cost[i] += u[i + 1] - u[i]
	cost[4] += 1
	_judge()


func _judge() -> void:
	if _pause > 0.0:
		_pause -= DT
		if _pause <= 0.0:
			_next()
		return
	var left := 0
	for f: Dictionary in _foes:
		if bool(f.alive) or (f.has("rise_at") and float(f.rise_at) >= 0.0):
			left += 1
	if _fight.has("wolves") and left > 0 and _t > 5.0 and ce._wolves.all(func(w: Dictionary) -> bool: return not bool(w.alive) or String(w.state) == "return"):
		left = 0                                      # the pack has broken off: the field is his
	var end := ""
	if hero.is_down():
		end = "down"
	elif left == 0 and not _chain.is_empty():
		_rest()
		return
	elif left == 0:
		end = "won"
	elif _fought >= TIMEOUT_S:
		end = "time"
	if end == "":
		return
	var w := lv._valley_spells().will_of(hero.actor_id)
	_res = {"win": end == "won", "end": end, "t": _fought, "lost": clampf(hero.vitals.max_hp - hero.vitals.hp, 0.0, 100.0), "will": float(w.cur) / float(w.max),
		"stam": bot.stam_sum / maxf(1.0, bot.stam_n), "casts": bot.casts.duplicate(), "swings": bot.swings, "left": left, "bound": int(SpellBinding.of_item(SpellBinding.in_hand(craft, SLOT)).get("left", 0))}
	bot = null
	_over.emit.call_deferred()


## Between two fights of a day: Will and breath come back by the game's own clocks, health does not, unless he can mend.
func _rest() -> void:
	_clear()
	var mends := craft.bridge().spellbook_of(SLOT).any(func(r: Dictionary) -> bool: return String(r.substance) == "sanctity" and String(r.form) == "touch")
	if mends:
		_pause = PAUSE_S
		return
	for _i in int(PAUSE_S / 0.1):
		lv._valley_spells()._regen_will(0.1)
		hero.vitals.tick(0.1)
	_next()


# ------------------------------------------------------------------------------------------------ how he is played

## One player, whatever he carries: the same eyes, the same hands. He sees a wind-up four times in five, a quarter to a
## little under half a second after it begins; answers a heavy one with a roll and any other with his guard, raised a third
## of a second before the blow at the soonest (so two in five are parries, as his weapon's window has it); walks out of
## a bolt's way; starts no blow or spell that would still be winding up when a foe's lands; strikes or casts in bursts
## of three with a breath between. Then his weapon decides where he stands: a fighter closes to his reach and falls back
## behind his guard when he is winded; a caster keeps KEEP_M, gives ground when they come nearer, and every BREAK_S may
## run for it. Neither leaves the ground he fights on (ROAM_M).
class Bot extends RefCounted:
	const SEES := 0.8
	const SEE_S := Vector2(0.25, 0.2)
	const KEEP_M := 6.0
	const BREAK_S := 6.0
	const BREAK_RUN_S := 1.1
	const ROAM_M := 10.0
	const TAB_S := 0.22
	const FEET := 0.5
	const FEET_S := 1.2
	const CAST_S := 0.45                           # the staff's wind-up (22 frames) and a little: what must be clear ahead

	var rig: Object
	var h: RigActor
	var lv: LivingValley
	var caster := false
	var see := SEES
	var feet := FEET
	var casts := {}
	var swings := 0
	var stam_sum := 0.0
	var stam_n := 0.0
	var _aim := INF
	var _was := {}
	var _guard := Vector2(-1.0, -1.0)
	var _roll_at := -1.0
	var _side_t := Vector2(-1.0, -1.0)
	var _burst := 0
	var _rest := 0.0
	var _hands := 0.0
	var _run_until := -1.0
	var _run_next := 0.0
	var _heavy_until := -1.0
	var _shot_at := -99.0
	var _pending := {}

	func _init(p_rig: Object, style: Dictionary) -> void:
		rig = p_rig
		lv = rig.lv
		h = rig.hero
		caster = String(BUILDS[rig.build_id].side) == "caster"
		see = float(style.get("sees", SEES))
		feet = float(style.get("feet", FEET))

	static func flat(a: Vector3, b: Vector3) -> float:
		return Vector2(a.x - b.x, a.z - b.z).length()

	func now() -> float:
		return rig._t

	func play(dt: float) -> void:
		stam_sum += h.vitals.stamina / h.vitals.max_stamina
		stam_n += 1.0
		if h.is_down():
			return
		var rows: Array[Dictionary] = rig.rows()
		var me := h.global_position
		var tgt := {}
		var td := INF
		var danger := INF                              # seconds until the next blow that can reach him lands
		var threat := {}
		for r: Dictionary in rows:
			var d := flat(r.feet, me)
			if d < td:
				td = d
				tgt = r
			var st := String(r.state)
			var casts_too := _casts(r)
			if st == "windup" and (d < 4.0 or (casts_too and d < 20.0)):
				var left := float(r.windup_sec) * (1.0 - float(r.windup_frac))
				if String(_was.get(r.id, "")) != "windup":
					_react(r, left, casts_too)
				if d < 4.0 and left < danger:
					danger = left
					threat = r
			elif st == "active" and d < 3.2:
				danger = 0.0
				threat = r if threat.is_empty() else threat
			_was[r.id] = st
		if tgt.is_empty():
			h.command(&"move", {"dir": Vector3.ZERO})
			_mend_himself()
			return
		var foe := threat if not threat.is_empty() else tgt
		_look(foe.feet if not (h.fsm.is_attack() and not _pending.is_empty()) else (_pending.at as Vector3), foe, dt)
		var to := ((tgt.feet as Vector3) - me) * Vector3(1, 0, 1)
		var fwd := to.normalized() if to.length() > 0.01 else Vector3.FORWARD
		if _roll_at >= 0.0 and now() >= _roll_at:
			_roll_at = -1.0
			var away := (me - (foe.feet as Vector3)) * Vector3(1, 0, 1)
			away = away.normalized() if away.length() > 0.01 else -fwd
			h.command(&"block", {"on": false})
			if h.dodge((Vector3(-away.z, 0.0, away.x) * _handed() + away * 0.5).normalized()):
				_pending = {}
				return
		var guarding := h.fsm.state == ActionFSM.State.BLOCK
		var want := now() >= _guard.x and now() <= _guard.y and _guard.x >= 0.0
		if want and not guarding and not h.fsm.is_attack():
			h.command(&"block", {"on": true})
		elif guarding and not want:
			h.command(&"block", {"on": false})
		if want and h.fsm.state == ActionFSM.State.BLOCK:
			h.command(&"move", {"dir": Vector3.ZERO if caster == false else -fwd * 0.6})
			return
		if now() >= _side_t.x and now() <= _side_t.y and _side_t.x >= 0.0:
			h.command(&"move", {"dir": Vector3(-fwd.z, 0.0, fwd.x) * _handed()})
			return
		if caster:
			_as_caster(rows, tgt, td, fwd, danger)
		else:
			_as_fighter(tgt, td, fwd, danger)

	func _handed() -> float:
		return 1.0 if rig._draw(9, 0) < 0.5 else -1.0

	func _casts(r: Dictionary) -> bool:
		return (rig.ce._targets_by_id.get(String(r.id), {}) as Dictionary).has("caster")

	## Nobody on the field: a hand that knows how sees to its own hurts, down to a third of its Will.
	func _mend_himself() -> void:
		if not caster or h.fsm.state != ActionFSM.State.IDLE or h.vitals.hp > h.vitals.max_hp - 15.0:
			return
		var sp := lv._valley_spells()
		var w := sp.will_of(h.actor_id)
		if float(w.cur) < float(w.max) * 0.35 or sp._hand_refuses(SLOT, "sanctity") != "":
			return
		var book := sp.spells_of(SLOT)
		for i in book.size():
			if book[i].has("composed") and String(book[i].school) == "sanctity" and String((book[i].recipe as Dictionary).form) == "touch":
				h.command(&"look", {"pitch": 0.0})
				sp.select_spell(SLOT, i)
				lv.action_press_cast()
				casts["sanctity touch"] = int(casts.get("sanctity touch", 0)) + 1

	## Gives he ground just now? Half the time he stands to what he is doing: nobody dances backwards through a whole fight.
	func _light_feet() -> bool:
		return RealmRng.draw_f01(rig._seed, 78, RealmRng.STREAM_SYS_DIAG, int(now() / FEET_S), 0) < feet

	func _look(at: Vector3, foe: Dictionary, dt: float) -> void:
		var me := h.global_position
		var yaw := atan2(at.x - me.x, at.z - me.z)
		_aim = yaw if _aim == INF else wrapf(_aim + clampf(angle_difference(_aim, yaw), -9.0 * dt, 9.0 * dt), -PI, PI)
		var chest := at + Vector3(0.0, float(foe.height) * 0.6, 0.0)
		var eye := me + Vector3(0.0, 1.34, 0.0)
		h.command(&"look", {"yaw": _aim, "pitch": atan2(chest.y - eye.y, flat(chest, eye))})

	func _react(r: Dictionary, left: float, spell: bool) -> void:
		if rig._draw(3, absi(hash(r.id)) % 60) > see:
			return
		var d: float = SEE_S.x + SEE_S.y * float(rig._draw(4, absi(hash(r.id)) % 60))
		if spell:
			_shot_at = now()
			_side_t = Vector2(now() + left, now() + left + 0.9)
			return
		if left < d:
			return
		if bool(r.heavy):
			_roll_at = now() + maxf(d, left - 0.16)
		else:
			_guard = Vector2(now() + maxf(d, left - lerpf(0.05, 0.35, float(rig._draw(6, absi(hash(r.id)) % 60)))), now() + left + 0.3)

	## Whether he may begin something that needs `need` seconds undisturbed.
	func _free(need: float, danger: float) -> bool:
		return danger > need and now() >= _rest and (h.fsm.state == ActionFSM.State.IDLE or (h.fsm.state == ActionFSM.State.RECOVER and not caster))

	func _beat() -> void:
		_burst += 1
		if _burst >= 3:
			_burst = 0
			_rest = now() + 0.5 + 0.4 * float(rig._draw(5))

	func _roam(dir: Vector3) -> Vector3:
		var out := (h.global_position - (rig.AT as Vector3)) * Vector3(1, 0, 1)
		if out.length() > ROAM_M and dir.dot(out.normalized()) > 0.0:
			var n := out.normalized()
			var along := Vector3(-n.z, 0.0, n.x)
			return (along * (1.0 if along.dot(dir) >= 0.0 else -1.0) - n * 0.2).normalized() * dir.length()
		return dir

	func _as_fighter(tgt: Dictionary, td: float, fwd: Vector3, danger: float) -> void:
		if _heavy_until >= 0.0:
			if now() >= _heavy_until:
				h.command(&"attack_release")
				_heavy_until = -1.0
			return
		var arch := lv._active_archetype()
		var tuned := CombatProfiles.resolve(arch, "tp")
		var reach := float(tuned.get("reach_m", 1.2)) + float(tgt.radius) * 0.5 + float(h.skill_mods.get("reach_add_m", 0.0))
		var cost := h.fsm.tuned_stamina(false)
		if h.vitals.stamina < cost * 1.2 and td < 4.0 and not h.fsm.is_attack():
			h.command(&"move", {"dir": _roam(-fwd) if _light_feet() else Vector3.ZERO})     # winded: out of their reach until it is back
			return
		if now() < _rest and td < 2.6 and not h.fsm.is_attack():
			h.command(&"move", {"dir": _roam(-fwd) if _light_feet() else Vector3.ZERO})     # between two bursts: a step out of it
			return
		if td > reach:
			h.command(&"move", {"dir": fwd, "sprint": td > 4.0})
		else:
			h.command(&"move", {"dir": -fwd * 0.5 if td < 0.9 else Vector3.ZERO})
		var w := float((tuned.get("light", {}) as Dictionary).get("w", 16)) / 60.0
		if td > reach + 0.25 or absf(angle_difference(h.rotation.y, atan2(fwd.x, fwd.z))) > 0.7:
			return
		if not _free(w + 0.12, danger) or h.vitals.stamina < cost * 0.8:
			return
		var reel := String(tgt.state) == "staggered"
		h.command(&"attack_press")
		swings += 1
		if reel and float(tgt.stagger_t) > 0.7 and h.vitals.stamina > h.fsm.tuned_stamina(true):
			_heavy_until = now() + 0.25
		else:
			h.command(&"attack_release")
		_beat()

	func _as_caster(rows: Array[Dictionary], tgt: Dictionary, td: float, fwd: Vector3, danger: float) -> void:
		if not _pending.is_empty() and not h.fsm.is_attack():
			_pending = {}
		if h.fsm.is_attack():
			h.command(&"move", {"dir": _roam(-fwd * (1.0 if td < KEEP_M and _light_feet() else 0.0))})
			return
		if now() < _run_until:
			h.command(&"look", {"yaw": atan2(-_roam(-fwd).x, -_roam(-fwd).z) + PI})
			h.command(&"move", {"dir": _roam(-fwd), "sprint": true})
			return
		if td < 2.2 and now() >= _run_next and _light_feet() and danger > 0.3 and h.fsm.state == ActionFSM.State.IDLE:
			_run_until = now() + BREAK_RUN_S
			_run_next = now() + BREAK_S
			return
		var dir := Vector3.ZERO
		if td < KEEP_M and _light_feet():
			dir = _roam(-fwd)
		elif td > KEEP_M + 6.0:
			dir = fwd
		h.command(&"move", {"dir": dir})
		if not _free(CAST_S, danger if td < 4.0 else INF) or now() < _hands:
			return
		var sp := lv._valley_spells()
		var pick := _pick(rows, tgt, td)
		if pick.is_empty() or sp.will_short(SLOT):
			if td < 1.9 and not pick.is_empty() or td < 1.9 and sp.will_short(SLOT):
				h.command(&"attack_press")                  # the wood, when the Will is gone
				h.command(&"attack_release")
				swings += 1
				_beat()
			return
		var n := sp.spells_of(SLOT).size()
		var cur := posmod(int(sp.selection.get(SLOT, 0)), n)
		if cur != int(pick.index):
			_hands = now() + TAB_S * float(posmod(int(pick.index) - cur, n))
			sp.select_spell(SLOT, int(pick.index))
			return
		if sp.will_short(SLOT):
			return
		_pending = {"at": tgt.feet}
		lv.action_press_cast()
		var key := "%s %s" % [pick.school, pick.form]
		casts[key] = int(casts.get(key, 0)) + 1
		_beat()

	## The first of his build's rules that holds and that he has: {index, school, form}.
	func _pick(rows: Array[Dictionary], tgt: Dictionary, td: float) -> Dictionary:
		var book := lv._valley_spells().spells_of(SLOT)
		for rule: Array in BUILDS[rig.build_id].spells:
			var at := -1
			for i in book.size():
				var has: bool = String(book[i].school) == String(rule[0]) and (String((book[i].recipe as Dictionary).form) == String(rule[1]) if book[i].has("composed") else String(rule[1]) == "bolt")
				if has:
					at = i
			if at < 0:
				continue
			var ok := true
			for c: String in rule.slice(2):
				ok = ok and _rule_holds(c, String(rule[1]), rows, tgt, td)
			if ok and lv._valley_spells()._hand_refuses(SLOT, String(rule[0])) == "":
				return {"index": at, "school": rule[0], "form": rule[1]}
		return {}

	func _rule_holds(c: String, form: String, rows: Array[Dictionary], tgt: Dictionary, td: float) -> bool:
		var sf := SpellField.of(lv)
		var word := c.get_slice(" ", 0)
		var arg := c.get_slice(" ", 1)
		match word:
			"near": return td <= float(arg)
			"far": return td >= float(arg)
			"has": return sf.has_status(String(tgt.id), arg)
			"not": return not sf.has_status(String(tgt.id), arg)
			"sound": return float(tgt.hp) > 0.35 * float(tgt.max_hp)     # worth a spell that only prepares the next
			"hurt": return h.vitals.max_hp - h.vitals.hp >= float(arg)
			"well": return h.vitals.hp > 0.45 * h.vitals.max_hp
			"alone": return td >= float(arg)
			"dead": return lv._in_dungeon
			"no_aura": return not sf._auras.has(SLOT)
			"none_laid": return lv.session.m9_spell_bridge.standing("rune" if form == "rune" else "ward").is_empty()
			"shot_at": return now() - _shot_at < 1.0
			"crowd":
				var n := 0
				for r: Dictionary in rows:
					n += int(flat(r.feet, tgt.feet) <= (3.6 if form in ["cone", "aura"] else 4.0))
				return n >= int(arg)
		push_error("no such rule: " + c)
		return false
