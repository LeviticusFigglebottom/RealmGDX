class_name TestArms
extends RefCounted
## For tests, films and frames only: a known rack of four on the quick bar (sword and heater shield, great Dane axe, bow,
## spell staff). In play nobody is given a weapon that is not theirs.


static func give(valley: Object) -> void:
	var rows := [["arming_sword", "steel", "heater_shield"], ["great_dane_axe", "steel", ""], ["recurve_bow", "steel", ""], ["spell_staff", "masterwork_gilt", ""]]
	for i in rows.size():
		valley.call(&"action_equip_weapon_in_slot", i + 1, rows[i][0], rows[i][1], rows[i][2])
	valley.call(&"action_select_weapon_slot", 1)
