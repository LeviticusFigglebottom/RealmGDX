extends "res://rig/tests/test_gear_on_back.gd"
## test_gear_on_back over every man and every state (about an hour).
## The rows of KNOWN are red and stay red until they are cured; no bound is widened for them. A red row that is not among them, or is worse by
## more than a centimetre, is said to be NEW.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/table_gear_on_back.gd

## Centimetres on d7e3cd2a31, and on 1a34f52f3a before it (0.0: it was within its bound there).
const KNOWN := {
	"GB1 crossbow_and_kite_cloak, gallop, stow_hip arming_sword": [8.5, 8.5],
	"GB1 crossbow_and_kite_cloak, halt, stow_hip arming_sword": [8.2, 8.2],
	"GB1 crossbow_and_kite_cloak, sneak, stow_hip arming_sword": [6.8, 6.8],
	"GB1 crossbow_and_kite_cloak, trot, stow_hip arming_sword": [8.7, 8.7],
	"GB1 dane, back, stow_back great_dane_axe": [6.3, 6.3],
	"GB1 dane, swim, stow_back great_dane_axe": [8.2, 8.2],
	"GB1 dane_and_heater, back, arms_back great_dane_axe": [6.3, 6.3],
	"GB1 dane_and_heater, stand, arms_back great_dane_axe": [6.2, 6.2],
	"GB1 dane_and_heater, swim, arms_back great_dane_axe": [8.2, 8.2],
	"GB1 halberd, back, stow_back halberd": [10.0, 10.0],
	"GB1 halberd, crouch, stow_back halberd": [7.9, 7.9],
	"GB1 halberd, halt, stow_back halberd": [6.3, 6.3],
	"GB1 halberd, run, stow_back halberd": [6.4, 6.4],
	"GB1 halberd, sprint, stow_back halberd": [6.2, 6.2],
	"GB1 halberd, stand, stow_back halberd": [11.3, 11.3],
	"GB1 halberd, swim, stow_back halberd": [12.9, 12.9],
	"GB1 halberd, walk, stow_back halberd": [10.5, 10.5],
	"GB1 heater_cloak, gallop, stow_hip arming_sword": [10.0, 10.0],
	"GB1 heater_cloak, halt, stow_hip arming_sword": [9.8, 9.8],
	"GB1 heater_cloak, sneak, stow_hip arming_sword": [8.3, 8.3],
	"GB1 heater_cloak, trot, stow_hip arming_sword": [10.3, 10.3],
	"GB1 kite_cloak, gallop, stow_hip arming_sword": [8.5, 8.5],
	"GB1 kite_cloak, halt, stow_hip arming_sword": [8.2, 8.2],
	"GB1 kite_cloak, sneak, stow_hip arming_sword": [6.8, 6.8],
	"GB1 kite_cloak, trot, stow_hip arming_sword": [8.7, 8.7],
	"GB1 spear_heater, swim, stow_back ash_spear": [7.7, 7.7],
	"GB2 bow_and_kite, back, shield_back kite_shield": [16.7, 16.7],
	"GB2 bow_and_kite, crouch, shield_back kite_shield": [14.7, 14.7],
	"GB2 bow_and_kite, fall, shield_back kite_shield": [14.6, 14.6],
	"GB2 bow_and_kite, gallop, shield_back kite_shield": [15.1, 15.1],
	"GB2 bow_and_kite, halt, shield_back kite_shield": [15.4, 15.4],
	"GB2 bow_and_kite, run, shield_back kite_shield": [21.0, 21.0],
	"GB2 bow_and_kite, sit, shield_back kite_shield": [25.2, 25.0],
	"GB2 bow_and_kite, sneak, shield_back kite_shield": [14.6, 14.6],
	"GB2 bow_and_kite, sprint, shield_back kite_shield": [15.2, 15.2],
	"GB2 bow_and_kite, stand, shield_back kite_shield": [15.9, 15.9],
	"GB2 bow_and_kite, swim, shield_back kite_shield": [16.2, 16.2],
	"GB2 bow_and_kite, trot, shield_back kite_shield": [14.7, 14.7],
	"GB2 bow_and_kite, walk, shield_back kite_shield": [16.3, 16.3],
	"GB2 bow_short, sit, stow_back recurve_bow": [13.3, 18.7],
	"GB2 bow_short, sneak, stow_back recurve_bow": [13.8, 0.0],
	"GB2 crossbow_and_kite_cloak, sit, shield_back kite_shield": [12.8, 46.0],
	"GB2 heater_short, gallop, shield_back heater_shield": [12.5, 12.5],
	"GB2 heater_short, sit, shield_back heater_shield": [14.8, 14.8],
	"GB2 kite_cloak, sit, shield_back kite_shield": [12.8, 12.8],
	"GB2 spear_heater, back, shield_back heater_shield": [14.6, 14.6],
	"GB2 spear_heater, run, shield_back heater_shield": [24.6, 24.6],
	"GB2 spear_heater, run, stow_back ash_spear": [18.8, 18.8],
	"GB2 spear_heater, swim, shield_back heater_shield": [14.4, 14.4],
	"GB2 spear_heater, walk, shield_back heater_shield": [14.6, 14.6],
	"GB4 bow_and_kite, run, shield_back kite_shield": [24.4, 24.4],
	"GB4 bow_and_kite, sit, shield_back kite_shield": [30.7, 27.8],
	"GB4 spear_heater, run, shield_back heater_shield": [26.5, 26.5],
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
