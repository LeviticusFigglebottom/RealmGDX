class_name CombatRules
extends RefCounted
## The combat formulas of COMBAT §6-7 as pure functions over the design data (no nodes), so tests and both
## input styles share them. Armour is not in M2 (the armour reduction term is 1.0 until gear lands).
##
##   raw = weapon[profile][type] x attack.dmg x heavy x stance.damage x direction_bias (directional only)
##   dmg = raw x zone x back (x1.25 from the rear) x difficulty x variance(0.92..1.08, combat.local)
##   difficulty v: damage to a player x v, damage by a player x 1/sqrt(v)

const VARIANCE := Vector2(0.92, 1.08)
const BACK_MULT := 1.25


## Friendly-fire damage multiplier from schema knob `combat.friendly_fire` ("off" -> 0.0, "reduced" -> 0.35, "full" -> 1.0).
static func friendly_fire_mult(overrides: Dictionary = {}) -> float:
	var mode := String(overrides.get("combat.friendly_fire", "reduced")).strip_edges().to_lower()
	match mode:
		"off":
			return 0.0
		"full":
			return 1.0
		"reduced":
			return 0.35
		_:
			return 0.35


## Max melee attack tokens per target from schema knob `combat.max_attackers` (0 = derive from `combat.difficulty`).
static func max_attackers_for(overrides: Dictionary = {}) -> int:
	if overrides.has("combat.max_attackers"):
		var raw: Variant = overrides["combat.max_attackers"]
		if (raw is int or raw is float) and not (raw is bool) and is_finite(float(raw)):
			var explicit := int(raw)
			if explicit > 0:
				return clampi(explicit, 1, 8)
	var diff := String(overrides.get("combat.difficulty", "normal")).strip_edges().to_lower()
	match diff:
		"story":
			return 1
		"easy", "forgiving":
			return 2
		"normal":
			return 3
		"hard":
			return 4
		"brutal":
			return 5
		_:
			return 3


## Stance modifiers with neutral defaults for every key the rules read.
static func stance_mods(stance: StringName) -> Dictionary:
	var m := {damage = 1.0, attack_speed = 1.0, attack_stamina = 1.0, block_stamina = 1.0, stamina_regen = 1.0,
		parry_window = 0.12, poise = 1.0, poise_damage = 1.0, move_speed = 1.0, forward_speed = 1.0, dodge_stamina = 1.0}
	m.merge(CombatData.stance(stance), true)
	return m


## Damage of a landed swing before the defender's block: {amount, type, raw}.
## a = {family, dir, heavy, stance, style, is_player, is_ally, shove, riposte}; zone; d_is_player; from_back; v (difficulty);
## rng (RandomNumberGenerator, combat.local) or null for the mean; overrides (optional config_overrides Dictionary).
static func damage(a: Dictionary, zone: StringName, d_is_player: bool, from_back: bool, v: float, rng: RandomNumberGenerator, overrides: Dictionary = {}) -> Dictionary:
	var dtype := "crush"
	var raw := 0.0
	if a.get("shove", false):
		raw = float(CombatData.shove().get("dmg_crush", 2.0))
	else:
		var fam: StringName = a.get("family", &"blade")
		var mv := CombatData.move(fam, a.get("dir", &"right"))
		var wd := CombatData.weapon_damage(fam, String(mv.get("uses", "swing")))
		dtype = wd[0]
		raw = float(wd[1]) * float(mv.get("dmg", 1.0))
		if a.get("heavy", false):
			raw *= float(CombatData.heavy_mods().get("dmg", 1.75))
		raw *= float(stance_mods(a.get("stance", &"")).damage)
		if a.get("style", &"simple") == &"directional":
			raw *= CombatData.direction_bias(fam, a.get("dir", &"right"))
		if a.get("riposte", false):
			raw *= float((CombatData.vitals().get("parry", {}).get("result", {}) as Dictionary).get("riposte_dmg", 1.5))
	var amt := raw * CombatData.zone_mult(zone)
	if from_back and zone == &"torso":
		amt *= BACK_MULT
	if d_is_player:
		amt *= v
	elif a.get("is_player", false):
		amt /= sqrt(maxf(v, 0.01))
	if bool(a.get("is_ally", false)):
		amt *= friendly_fire_mult(overrides)
	if rng != null:
		amt *= rng.randf_range(VARIANCE.x, VARIANCE.y)
	return {amount = amt, type = dtype, raw = raw}


## Stamina an attack costs: movesets stamina x weapon stamina x stance.attack_stamina (x heavy_mods.stamina).
static func attack_stamina(family: StringName, dir: StringName, heavy: bool, stance: StringName) -> float:
	var c := float(CombatData.move(family, dir).get("stamina", 10.0)) * float(CombatData.weapon_for(family).get("stamina", 1.0))
	c *= float(stance_mods(stance).attack_stamina)
	if heavy:
		c *= float(CombatData.heavy_mods().get("stamina", 2.2))
	return c


## Poise damage of a landed hit: 10 x weapon.poise x attack.poise x stance.poise_damage (x heavy).
static func poise_damage(family: StringName, dir: StringName, heavy: bool, stance: StringName, shove := false) -> float:
	if shove:
		return 10.0 * float(CombatData.shove().get("poise", 1.5))
	var p := 10.0 * float(CombatData.weapon_for(family).get("poise", 1.0)) * float(CombatData.move(family, dir).get("poise", 1.0))
	p *= float(stance_mods(stance).get("poise_damage", 1.0))
	if heavy:
		p *= float(CombatData.heavy_mods().get("poise", 2.2))
	return p


## Guard (COMBAT §6): a block costs blocked x 0.9 x stability x stance.block_stamina x mode.stamina_mult; (1 - block_eff)
## + chip passes. Returns {cost, pass_frac}. mode = &"simple" | &"directional" | &"assist".
## `held`: the row of what the blow is caught on, the shield on the arm (shields.json) or the weapon in the hand
## (weapons.json); {} is the family's usual weapon. A weapon holds a blow with more strain than any shield
## (vitals.json guard.weapon_stability).
static func block_cost(blocked: float, family: StringName, stance: StringName, mode: StringName, held: Dictionary = {}) -> Dictionary:
	var mm := 1.0
	var chip := 0.0
	match mode:
		&"simple":
			var b: Dictionary = CombatData.input_mode(&"simple").get("block", {})
			mm = float(b.get("stamina_mult", 1.25))
			chip = float(b.get("chip_through", 0.0))
		&"assist":
			mm = 1.15
	var row := held if not held.is_empty() else CombatData.weapon_for(family)
	var eff := float(row.get("block_eff", 0.5))
	var hands: Variant = row.get("hands", 1)            # (a weapon for one hand or two counts as held in one)
	if int((hands as Array)[0] if hands is Array else hands) >= 2:
		eff += 0.05
	var hold := float(row.get("stability", (CombatData.vitals().get("guard", {}) as Dictionary).get("weapon_stability", 1.35)))
	return {cost = blocked * 0.9 * hold * float(stance_mods(stance).block_stamina) * mm, pass_frac = clampf(1.0 - eff + chip, 0.0, 1.0)}


## Directional style: the side a player guards to stop a swing. Swings are named by the hand that makes them (a cut from HIS
## right comes at your left), guards by where you move the mouse, so the two sides change places.
static func guard_side(swing: StringName) -> StringName:
	return &"left" if swing == &"right" else (&"right" if swing == &"left" else swing)


## Directional style: does a foe with its guard up stop a swing from `swing`? It reads the side if the wind-up gives it
## the time (read_delay); else it guesses, half the time the side it was last cut from (input_modes npc_reading).
## `salt` makes the guess (no random stream is drawn).
static func npc_guards(swing: StringName, windup_s: float, skill: float, last_seen: StringName, salt: int) -> bool:
	if windup_s >= read_delay(skill, 0.0, 0.0):
		return true
	var h := absi(hash(salt))
	if last_seen != &"" and h % 2 == 0:
		return last_seen == swing
	return [&"right", &"left", &"overhead", &"thrust"][(h / 2) % 4] == swing


## Parry window (seconds after raising the guard): stance.parry_window x weapon.parry.
static func parry_window(family: StringName, stance: StringName) -> float:
	return float(stance_mods(stance).parry_window) * float(CombatData.weapon_for(family).get("parry", 1.0))


## What 0 hp means for an NPC (defeat.json downed_or_dead): dies on a cut/pierce/heat/charge killing
## blow with overkill >= 30 (or >= 15 for heavy edged weapons), or a head hit with overkill >= 15;
## blunt, unarmed and shoves knock out.
static func npc_falls(dtype: String, zone: StringName, overkill: float, family: StringName, shove: bool) -> StringName:
	if shove or family == &"" or family == &"unarmed" or family == &"blunt" or dtype == "crush":
		return &"downed"
	if dtype in ["cut", "pierce", "heat", "charge"] and (overkill >= 30.0 or (family == &"heavy" and overkill >= 15.0)):
		return &"dead"
	if zone == &"head" and overkill >= 15.0:
		return &"dead"
	return &"downed"


## NPC block-direction read delay (input_modes directional.npc_reading): 0.38 - 0.20 skill - 0.06 Calm+ + 0.08 Hot+.
static func read_delay(skill: float, calm: float, hot: float) -> float:
	return maxf(0.05, 0.38 - 0.20 * skill - 0.06 * maxf(calm, 0.0) + 0.08 * maxf(hot, 0.0))
