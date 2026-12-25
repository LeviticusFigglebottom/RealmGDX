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
	var zzt := Time.get_ticks_usec()
	if host == null or not is_instance_valid(host):
		return null
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd book:17")
	var s: Object = host.get(&"session") as Object
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd book:18")
	return SkillBook.of(s) if s != null else null


static func slot_of(host: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	if slot >= 0:
		return slot
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd slot_of:24")
	return int(host.get(&"local_slot")) if host != null and is_instance_valid(host) and host.get(&"local_slot") != null else 0


## The skill family of the weapon in `slot`'s hand ("blade", "heavy", "polearm", "short", "ranged", "unarmed"), or "".
static func family_in_hand(host: Object, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if host == null or not is_instance_valid(host):
		return ""
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_in_hand:31")
	var lo: Variant = host.call(&"fight_loadout", slot) if host.has_method(&"fight_loadout") else host.get(&"weapon_loadout")
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_in_hand:32")
	if not (lo is WeaponLoadoutController):
		return ""
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_in_hand:34")
	var wid := String((lo as WeaponLoadoutController).get_active_loadout().get("weapon_id", ""))
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_in_hand:35")
	return family_of(host, wid)


## A weapon id or a family word (blunt -> heavy) as a skill family, or "".
static func family_of(host: Object, weapon_or_family: String) -> String:
	var zzt := Time.get_ticks_usec()
	if weapon_or_family == "":
		return ""
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_of:42")
	var s: Object = host.get(&"session") as Object if host != null and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_of:43")
	var prog: Object = s.get(&"progression") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_of:44")
	var ws: WeaponSkills = prog.get(&"weapon_skills") as WeaponSkills if prog != null else null
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_of:45")
	var fam := ws.resolve_skill_family(weapon_or_family) if ws != null else ""
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_of:46")
	if fam == "":
		var fb: Dictionary = WeaponLoadoutController.FALLBACK_WEAPONS.get(weapon_or_family, {})
		var f2 := String(fb.get("family", weapon_or_family))
		f2 = "unarmed" if f2 == "fist" else f2
		fam = String(WeaponSkills.SUBFAMILY_TO_SKILL.get(f2, f2))
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_of:51")
	return fam if WeaponSkills.CANONICAL_FAMILIES.has(fam) else ""


## SkillBook.fx of "<family in hand><what>" (`what` begins with the dot: ".damage_mult") for `slot` at `scope`.
static func fx(host: Object, slot: int, what: String, scope: String = "self") -> float:
	var zzt := Time.get_ticks_usec()
	var sl := slot_of(host, slot)
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd fx:57")
	return family_fx(host, sl, family_in_hand(host, sl), what, scope)


## SkillBook.fx of "<family><what>" for `slot` at `scope` (a war band member's family, a known weapon).
static func family_fx(host: Object, slot: int, family: String, what: String, scope: String = "self") -> float:
	var zzt := Time.get_ticks_usec()
	var b := book(host)
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_fx:63")
	var key := family + what
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_fx:64")
	if b == null or family == "" or not b.effect_keys.has(key):
		return 1.0 if what.ends_with("_mult") else 0.0
	zzt = LoadTrace.zz(zzt, "sk_weapon_fx.gd family_fx:66")
	return b.fx(slot_of(host, slot), key, scope)
