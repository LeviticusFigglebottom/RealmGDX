class_name SkWeaponFx
extends RefCounted
## Cloud SK (part might, shared by every weapon family): the skill tree's weapon keys read at the blow. A key is
## "<family>.<what>" (blade.damage_mult, short.damage_mult, ...); the family is the weapon in the hero's hand
## (WeaponLoadoutController.get_active_loadout().weapon_id resolved by WeaponSkills.resolve_skill_family, as
## ValleySkillsLife.weapon_key does), so one consumer serves all six families: a part that registers
## "<its family>.<what>" in its own skill file gets it read here with no new code.
##
## `host` is the fight's host (LivingValley, duck-typed: session, local_slot, fight_loadout(slot) or weapon_loadout).
## Identity (1 for a multiplier, 0 for an add) when there is no book, no weapon, or the key is not registered.
## No state, no RNG.


static func book(host: Object) -> SkillBook:
	if host == null or not is_instance_valid(host):
		return null
	var s: Object = host.get(&"session") as Object
	return SkillBook.of(s) if s != null else null


static func slot_of(host: Object, slot: int) -> int:
	if slot >= 0:
		return slot
	return int(host.get(&"local_slot")) if host != null and is_instance_valid(host) and host.get(&"local_slot") != null else 0


## The skill family of the weapon in `slot`'s hand ("blade", "heavy", "polearm", "short", "ranged", "unarmed"), or "".
static func family_in_hand(host: Object, slot: int) -> String:
	if host == null or not is_instance_valid(host):
		return ""
	var lo: Variant = host.call(&"fight_loadout", slot) if host.has_method(&"fight_loadout") else host.get(&"weapon_loadout")
	if not (lo is WeaponLoadoutController):
		return ""
	var wid := String((lo as WeaponLoadoutController).get_active_loadout().get("weapon_id", ""))
	return family_of(host, wid)


## A weapon id or a family word (blunt -> heavy) as a skill family, or "".
static func family_of(host: Object, weapon_or_family: String) -> String:
	if weapon_or_family == "":
		return ""
	var s: Object = host.get(&"session") as Object if host != null and is_instance_valid(host) else null
	var prog: Object = s.get(&"progression") as Object if s != null else null
	var ws: WeaponSkills = prog.get(&"weapon_skills") as WeaponSkills if prog != null else null
	var fam := ws.resolve_skill_family(weapon_or_family) if ws != null else ""
	if fam == "":
		var fb: Dictionary = WeaponLoadoutController.FALLBACK_WEAPONS.get(weapon_or_family, {})
		var f2 := String(fb.get("family", weapon_or_family))
		f2 = "unarmed" if f2 == "fist" else f2
		fam = String(WeaponSkills.SUBFAMILY_TO_SKILL.get(f2, f2))
	return fam if WeaponSkills.CANONICAL_FAMILIES.has(fam) else ""


## SkillBook.fx of "<family in hand><what>" (`what` begins with the dot: ".damage_mult") for `slot` at `scope`.
static func fx(host: Object, slot: int, what: String, scope: String = "self") -> float:
	var sl := slot_of(host, slot)
	return family_fx(host, sl, family_in_hand(host, sl), what, scope)


## SkillBook.fx of "<family><what>" for `slot` at `scope` (a war band member's family, a known weapon).
static func family_fx(host: Object, slot: int, family: String, what: String, scope: String = "self") -> float:
	var b := book(host)
	var key := family + what
	if b == null or family == "" or not b.effect_keys.has(key):
		return 1.0 if what.ends_with("_mult") else 0.0
	return b.fx(slot_of(host, slot), key, scope)
