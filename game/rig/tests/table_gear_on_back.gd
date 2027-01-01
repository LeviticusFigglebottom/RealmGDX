extends "res://rig/tests/test_gear_on_back.gd"
## test_gear_on_back over every man and every state (about an hour).
## The rows of KNOWN are red and stay red until they are cured; no bound is widened for them. A red row that is not among them, or is worse by
## more than a centimetre, is said to be NEW.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/table_gear_on_back.gd

## Centimetres on 18945d4441 (the bow flat, long shafts at 35 degrees, the scabbard closer to his leg) with the one cloak and the board that gives, and on d7e3cd2a31 before it (0.0: it is,
## or was, within its bound there; a row that is 0.0 now is NEW if it comes back).
const KNOWN := {
	"GB1 crossbow_and_kite_cloak, gallop, stow_hip arming_sword": [0.0, 8.5],
	"GB1 crossbow_and_kite_cloak, halt, stow_hip arming_sword": [0.0, 8.2],
	"GB1 crossbow_and_kite_cloak, sneak, stow_hip arming_sword": [0.0, 6.8],
	"GB1 crossbow_and_kite_cloak, trot, stow_hip arming_sword": [0.0, 8.7],
	"GB1 dane, back, stow_back great_dane_axe": [0.0, 6.3],
	"GB1 dane, swim, stow_back great_dane_axe": [0.0, 8.2],
	"GB1 dane_and_heater, back, arms_back great_dane_axe": [0.0, 6.3],
	"GB1 dane_and_heater, stand, arms_back great_dane_axe": [0.0, 6.2],
	"GB1 dane_and_heater, swim, arms_back great_dane_axe": [0.0, 8.2],
	"GB1 halberd, back, stow_back halberd": [0.0, 10.0],
	"GB1 halberd, crouch, stow_back halberd": [0.0, 7.9],
	"GB1 halberd, halt, stow_back halberd": [0.0, 6.3],
	"GB1 halberd, run, stow_back halberd": [0.0, 6.4],
	"GB1 halberd, sprint, stow_back halberd": [0.0, 6.2],
	"GB1 halberd, stand, stow_back halberd": [0.0, 11.3],
	"GB1 halberd, swim, stow_back halberd": [0.0, 12.9],
	"GB1 halberd, walk, stow_back halberd": [0.0, 10.5],
	"GB1 heater_cloak, back, stow_hip arming_sword": [6.4, 0.0],
	"GB1 heater_cloak, gallop, stow_hip arming_sword": [0.0, 10.0],
	"GB1 heater_cloak, halt, stow_hip arming_sword": [0.0, 9.8],
	"GB1 heater_cloak, sneak, stow_hip arming_sword": [0.0, 8.3],
	"GB1 heater_cloak, trot, stow_hip arming_sword": [0.0, 10.3],
	"GB1 heater_cloak, walk, stow_hip arming_sword": [6.8, 0.0],
	"GB1 kite_cloak, gallop, stow_hip arming_sword": [0.0, 8.5],
	"GB1 kite_cloak, halt, stow_hip arming_sword": [0.0, 8.2],
	"GB1 kite_cloak, sneak, stow_hip arming_sword": [0.0, 6.8],
	"GB1 kite_cloak, trot, stow_hip arming_sword": [0.0, 8.7],
	"GB1 spear_heater, swim, stow_back ash_spear": [0.0, 7.7],
	"GB2 bow_and_kite, back, shield_back kite_shield": [15.1, 16.7],
	"GB2 bow_and_kite, crouch, shield_back kite_shield": [12.8, 14.7],
	"GB2 bow_and_kite, fall, shield_back kite_shield": [12.0, 14.6],
	"GB2 bow_and_kite, gallop, shield_back kite_shield": [12.1, 15.1],
	"GB2 bow_and_kite, halt, shield_back kite_shield": [12.8, 15.4],
	"GB2 bow_and_kite, run, shield_back kite_shield": [18.9, 21.0],
	"GB2 bow_and_kite, sit, shield_back kite_shield": [15.0, 25.2],
	"GB2 bow_and_kite, sneak, shield_back kite_shield": [12.9, 14.6],
	"GB2 bow_and_kite, sprint, shield_back kite_shield": [12.2, 15.2],
	"GB2 bow_and_kite, stand, shield_back kite_shield": [13.1, 15.9],
	"GB2 bow_and_kite, swim, shield_back kite_shield": [15.0, 16.2],
	"GB2 bow_and_kite, trot, shield_back kite_shield": [12.0, 14.7],
	"GB2 bow_and_kite, walk, shield_back kite_shield": [14.8, 16.3],
	"GB2 bow_short, sit, stow_back recurve_bow": [0.0, 13.3],
	"GB2 bow_short, sneak, stow_back recurve_bow": [0.0, 13.8],
	"GB2 crossbow_and_kite_cloak, gallop, shield_back kite_shield": [12.8, 0.0],
	"GB2 crossbow_and_kite_cloak, sit, shield_back kite_shield": [14.6, 12.8],
	"GB2 dane_and_heater, sit, shield_back heater_shield": [13.6, 0.0],
	"GB2 heater_cloak, sit, shield_back heater_shield": [12.5, 0.0],
	"GB2 heater_short, gallop, shield_back heater_shield": [12.5, 12.5],
	"GB2 heater_short, sit, shield_back heater_shield": [14.8, 14.8],
	"GB2 kite_cloak, gallop, shield_back kite_shield": [12.8, 0.0],
	"GB2 kite_cloak, sit, shield_back kite_shield": [14.6, 12.8],
	"GB2 spear_heater, back, shield_back heater_shield": [0.0, 14.6],
	"GB2 spear_heater, run, shield_back heater_shield": [0.0, 24.6],
	"GB2 spear_heater, run, stow_back ash_spear": [0.0, 18.8],
	"GB2 spear_heater, sit, shield_back heater_shield": [12.6, 0.0],
	"GB2 spear_heater, swim, shield_back heater_shield": [17.3, 14.4],
	"GB2 spear_heater, walk, shield_back heater_shield": [0.0, 14.6],
	"GB4 bow_and_kite, run, shield_back kite_shield": [22.1, 24.4],
	"GB4 bow_and_kite, sit, shield_back kite_shield": [0.0, 30.7],
	"GB4 spear_heater, run, shield_back heater_shield": [0.0, 26.5],
}


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_n += 1
	if ok:
		return
	_bad += 1
	var row := id + " " + what.get_slice(":", 0)
	var cm := what.substr(what.find(": ") + 2).trim_prefix("its middle ").to_float()
	if KNOWN.has(row) and cm <= float(KNOWN[row][0]) + 1.0:
		print("  [FAIL] %s :: %s (known: %.1f, before %.1f)" % [id, what, KNOWN[row][0], KNOWN[row][1]])
	else:
		print("  [FAIL] NEW %s :: %s" % [id, what])
