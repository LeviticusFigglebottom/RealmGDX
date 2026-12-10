extends RefCounted
## Client preferences for one local player (MULTIPLAYER_READY rule 10: camera, combat.style, gore and mouse
## sensitivity are per-player prefs, not world config). Saved to user://m2_prefs_<slot>.cfg.
## combat.style reaches the actor only through the `prefs` command; the rest is presentation.

const STYLES := ["simple", "directional"]
const CAMERAS := ["first_person", "third_person"]
const GORE := ["off", "low", "full"]

var slot := 0
var combat_style := "simple"          # combat.style (schema default)
var camera := "first_person"          # camera.default (schema default)
var gore := "low"                     # content.gore (schema default)
var mouse_sensitivity := 1.0          # x PlayerController.SENS


static func load_prefs(p_slot: int) -> RefCounted:
	var p: RefCounted = load("res://scenes/inn/player_prefs.gd").new()
	p.slot = p_slot
	var knobs := CombatData.knob_defaults()
	p.combat_style = String(knobs.get("combat.style", "simple"))
	p.gore = String(knobs.get("content.gore", "low"))
	var cf := ConfigFile.new()
	if cf.load(p.path()) == OK:
		p.combat_style = String(cf.get_value("prefs", "combat.style", p.combat_style))
		p.camera = String(cf.get_value("prefs", "camera", p.camera))
		p.gore = String(cf.get_value("prefs", "content.gore", p.gore))
		p.mouse_sensitivity = float(cf.get_value("prefs", "mouse_sensitivity", p.mouse_sensitivity))
	if not p.combat_style in STYLES:
		p.combat_style = "simple"
	if not p.camera in CAMERAS:
		p.camera = "first_person"
	if not p.gore in GORE:
		p.gore = "low"
	p.mouse_sensitivity = clampf(p.mouse_sensitivity, 0.2, 4.0)
	return p


func path() -> String:
	return "user://m2_prefs_%d.cfg" % slot


func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("prefs", "combat.style", combat_style)
	cf.set_value("prefs", "camera", camera)
	cf.set_value("prefs", "content.gore", gore)
	cf.set_value("prefs", "mouse_sensitivity", mouse_sensitivity)
	cf.save(path())
