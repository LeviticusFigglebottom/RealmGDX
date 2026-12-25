class_name CreatorJourney
extends RefCounted
## Where the character creator's chunk meets the running game (docs/slice/creator/SCHEMA.md section 5). P5.
## Pure helpers the menu, the launcher and the scenes call, so each of those keeps a one-line hook.

const JourneyStartT := preload("res://scenes/valley/journey_start.gd")
## Copper pennies per crown (JourneyPurse.CP_PER_CROWN on ws7b; the valley purse counts cp, backgrounds crowns).
const CP_PER_CROWN := 10
const ARCHETYPE_FALLBACK := {"adopt_notable": "history_forged"}


## The creator chunk a world config or a booted session carries ({} for quick launches and old saves).
static func creator_from(session_config: Dictionary, session: Object = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session != null:
		var j: Variant = session.get("journey")
		if j is Dictionary and (j as Dictionary).get("creator") is Dictionary:
			return (j as Dictionary).creator
	zzt = LoadTrace.zz(zzt, "creator_journey.gd creator_from:18")
	var c: Variant = session_config.get("creator", {})
	zzt = LoadTrace.zz(zzt, "creator_journey.gd creator_from:19")
	return c if c is Dictionary else {}


## The player's body for `slot` in a scene booted from `session_config` (and `session` when the scene has one).
## Registers the creator for the slot so later spawns in the same scene (respawns, hamlet rebuilds) agree.
static func hero_desc(session_config: Dictionary, slot: int, session: Object = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := creator_from(session_config, session)
	zzt = LoadTrace.zz(zzt, "creator_journey.gd hero_desc:26")
	if c.get("appearance") is Dictionary:
		HeroLook.set_creator_for_slot(slot, c)
	zzt = LoadTrace.zz(zzt, "creator_journey.gd hero_desc:28")
	return HeroLook.rig_desc_for(c, slot)


## The drive whose OPENING family is `archetype` (a spawn picker background family), "" when none is.
static func drive_for_archetype(archetype: String) -> String:
	var zzt := Time.get_ticks_usec()
	for o_v: Variant in CreatorRules.stage("drive").get("options", []):
		var o: Dictionary = o_v
		if o.get("opening") is Dictionary and String((o.opening as Dictionary).get("background_archetype", "")) == archetype:
			return String(o.get("id", ""))
	zzt = LoadTrace.zz(zzt, "creator_journey.gd drive_for_archetype:37")
	return ""


## The body for `slot` in a scene without a session of its own (inn, hamlet, dungeon): the slot's character when
## the journey has one (the launcher registers it), else `fallback` (each scene's own default body, unchanged).
static func slot_desc_or(slot: int, fallback: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := HeroLook.creator_for_slot(slot)
	zzt = LoadTrace.zz(zzt, "creator_journey.gd slot_desc_or:44")
	return HeroLook.rig_desc_for(c, slot) if c.get("appearance") is Dictionary else fallback


## The spawn picker background to join with: the one whose family the creator's drive asks for, else its
## fallback family, else the currently selected one. Returns its id ("" = keep the selection). The current
## selection is kept when it already is of the wanted family.
static func pick_background(backgrounds: Array, creator: Dictionary, current_id := "") -> String:
	var zzt := Time.get_ticks_usec()
	var der: Dictionary = creator.get("derived", {}) if creator.get("derived") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "creator_journey.gd pick_background:52")
	var want := String(der.get("background_archetype", ""))
	zzt = LoadTrace.zz(zzt, "creator_journey.gd pick_background:53")
	if want == "":
		return ""
	zzt = LoadTrace.zz(zzt, "creator_journey.gd pick_background:55")
	for bg_v: Variant in backgrounds:
		if bg_v is Dictionary and String((bg_v as Dictionary).get("id", "")) == current_id \
				and String((bg_v as Dictionary).get("archetype", "")) in [want, String(ARCHETYPE_FALLBACK.get(want, want))]:
			return current_id
	zzt = LoadTrace.zz(zzt, "creator_journey.gd pick_background:59")
	for pass_i in 2:
		var arch := want if pass_i == 0 else String(ARCHETYPE_FALLBACK.get(want, ""))
		if arch == "":
			continue
		for bg_v: Variant in backgrounds:
			if bg_v is Dictionary and String((bg_v as Dictionary).get("archetype", "")) == arch:
				return String((bg_v as Dictionary).get("id", ""))
	zzt = LoadTrace.zz(zzt, "creator_journey.gd pick_background:66")
	return ""


## The background record as the journey keeps it, with the creator's name and the drive's family.
static func background_with_creator(bg: Dictionary, creator: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := bg.duplicate(true)
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:72")
	if creator.is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:74")
	var nm := String(creator.get("name", "")).strip_edges()
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:75")
	if nm != "":
		out["character_name"] = nm
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:77")
	var der: Dictionary = creator.get("derived", {}) if creator.get("derived") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:78")
	var arch := String(der.get("background_archetype", ""))
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:79")
	if arch != "" and JourneyStartT.FAMILY_TO_PRESET.has(arch):
		out["archetype"] = arch
	# The purse and kit go through the background, the one path a journey's start coin and kit take (ws7b
	# JourneyPurse.apply_background_start: `starting_coin` in crowns, 1 crown = CP_PER_CROWN cp; `starting_gear`).
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:83")
	if bool(bg.get("takeover", false)):
		return out                       # their own purse and things, not a stranger's
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:85")
	if der.has("coin_cp"):
		out["starting_coin"] = int(round(float(der.coin_cp) / float(CP_PER_CROWN)))
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:87")
	if der.get("kit") is Array and not (der.kit as Array).is_empty():
		out["starting_gear"] = (der.kit as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "creator_journey.gd background_with_creator:89")
	return out


## The creator's loadout into a fresh WeaponLoadoutController: slot 1 first and active. Returns slots set.
static func apply_loadout(ctrl: WeaponLoadoutController, creator: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	if ctrl == null:
		return 0
	zzt = LoadTrace.zz(zzt, "creator_journey.gd apply_loadout:96")
	ctrl.clear_loadout()
	zzt = LoadTrace.zz(zzt, "creator_journey.gd apply_loadout:97")
	var der: Dictionary = creator.get("derived", {}) if creator.get("derived") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "creator_journey.gd apply_loadout:98")
	var rows: Array = der.get("loadout", [])
	zzt = LoadTrace.zz(zzt, "creator_journey.gd apply_loadout:99")
	var n := 0
	zzt = LoadTrace.zz(zzt, "creator_journey.gd apply_loadout:100")
	for i in mini(rows.size(), WeaponLoadoutController.SLOT_COUNT):
		var r: Array = rows[i]
		if r.is_empty():
			continue
		ctrl.equip_slot(i + 1, String(r[0]), String(r[1]) if r.size() > 1 else "iron", String(r[2]) if r.size() > 2 else "")
		n += 1
	zzt = LoadTrace.zz(zzt, "creator_journey.gd apply_loadout:106")
	if n > 0:
		ctrl.select_slot(1)
	zzt = LoadTrace.zz(zzt, "creator_journey.gd apply_loadout:108")
	return n
