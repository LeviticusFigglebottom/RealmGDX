class_name InnGuest
extends RefCounted
## The regulars of the Sunken Flagon as people of the same make as everybody else: a body from NpcAssembler (so they have
## human proportions and the rig's own sit and drink poses) and a face of their own from NamedFaces. Looks only; who they
## are and what they do stays in inn_cast.json.

## Off: the inn's first figures (InnkeeperBuilder, PatronBuilder), as they were.
static var enabled := true

## inn_cast key -> the person NpcAssembler dresses.
const PEOPLE := {
	&"marta": {person_seed = 7919, role = &"tavernkeep", sex = &"f", age_band = &"adult", named = &"marta_quillfeather"},
	&"brannoc": {person_seed = 4211, role = &"herder", sex = &"m", age_band = &"adult", named = &"brannoc_ashby"},
	&"odile": {person_seed = 7971, role = &"priest", sex = &"f", age_band = &"adult", named = &"odile_vane"},
	&"wendel": {person_seed = 7932, role = &"farmer", sex = &"m", age_band = &"elder", named = &"wendel_marsh"},
	&"pip": {person_seed = 5113, role = &"entertainer", sex = &"m", age_band = &"youth", named = &"pip_larkspur"},
	&"harl": {person_seed = 6029, role = &"laborer", sex = &"m", age_band = &"adult", named = &"harl_tenpenny"},
	&"mags": {person_seed = 3407, role = &"artisan", sex = &"f", age_band = &"elder", named = &"mags_thornbury"},
	&"tobble": {person_seed = 8861, role = &"laborer", sex = &"m", age_band = &"adult", named = &"tobble_brask"},
	&"rusk": {person_seed = 2719, role = &"guard", sex = &"m", age_band = &"adult", named = &"rusk_hallam"},
}


## The rig description of a regular; {} for somebody not in the table (the caller keeps its own figure).
static func desc(key: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not enabled or not PEOPLE.has(key):
		return {}
	zzt = LoadTrace.zz(zzt, "inn_guest.gd desc:28")
	return NpcAssembler.build_rig_desc(NpcAssembler.look_for(PEOPLE[key]))
