class_name BuildingState
extends RefCounted
## What a building's Chronicle history says it looks like now (GAME_PLAN §4.11 step 6, STRUCTURES §8.6,
## STYLE_RULES §8, COTTAGE_GRAMMAR.md §1.1). Read from the descriptor row: flags, condition, burn and the
## ordered history (founded, built, expanded, burned, rebuilt, abandoned, converted, reoccupied, demolished,
## cleared).
##
## state.kind:
##   &"standing"  lived in (or worn/abandoned), in its own style band
##   &"rebuilt"   rebuilt after a fire or a firebreak: a newer style band (one roof-ladder step up, fresh
##                limewash/band and timber over an older sooted plinth), and scorch kept in the yard
##   &"ruin"      burned and not rebuilt (RUINED / burning / open burn): the frame survives as char, the
##                infill and roof are gone, an ash floor
##   &"cleared"   the ruin was cleared away (CLEARED, or a `cleared` change last): foundations and weeds
## Orthogonal marks: expanded (an extension: wing or outshot), abandoned (decay: boarded and broken lights,
## moss, weeds, unfurnished interior), worn (explicit condition override or low int condition), scorched
## (a fire touched the plot at some time), converted (type changed).

var kind := &"standing"
var expanded := false
var abandoned := false
var worn := false
var scorched := false
var converted := false
var burned_n := 0             # burned or demolished entries in the history
var rebuilt_n := 0
var era := 0                  # style band: 0 = the founders' band; +1 per rebuild
var age_years := 0
var last_change := ""


static func of(b: Dictionary, tick_now: int) -> BuildingState:
	var s := BuildingState.new()
	var flags: Array = b.get("flags", [])
	var hist: Array = b.get("history", [])
	var burned_open := false     # burned (or pulled down as a firebreak) and not yet rebuilt
	var abandoned_hist := false
	for h: Dictionary in hist:
		var c := String(h.get("change", ""))
		s.last_change = c
		match c:
			"expanded":
				s.expanded = true
			"burned", "demolished":
				s.burned_n += 1
				s.scorched = true
				burned_open = true
			"rebuilt":
				s.rebuilt_n += 1
				s.era += 1
				burned_open = false
				abandoned_hist = false
			"cleared":
				burned_open = false
				abandoned_hist = false
			"converted":
				s.converted = true
			"abandoned":
				abandoned_hist = true
			"reoccupied", "built", "founded":
				abandoned_hist = false
	s.abandoned = ("abandoned" in flags) or abandoned_hist
	var cond_v: Variant = b.get("condition", 255)
	var cond_str := String(cond_v).to_lower() if (cond_v is String or cond_v is StringName) else ""
	var cond_int := int(cond_v) if cond_str == "" else 255
	var burn_val := int(b.get("burn", 0))
	# Current active burn > 0 (not cleared by a string "rebuilt" or "new" override) means burned/ruined NOW,
	# even if an earlier rebuild existed in history (Chronicle resets burn=0 on rebuild).
	if burn_val > 0 and not (cond_str in ["rebuilt", "new", "worn", "cleared"]):
		s.scorched = true
		burned_open = true
	if cond_str == "worn" or (cond_str == "" and cond_int > 0 and cond_int <= 180):
		s.worn = true
	var ruined: bool = "ruined" in flags or "burning" in flags or (cond_str == "" and cond_int == 0) or cond_str in ["ruined", "burned"]
	if cond_str == "cleared" or (cond_str == "" and ("cleared" in flags or s.last_change == "cleared")):
		s.kind = &"cleared"
	elif cond_str in ["ruined", "burned"]:
		s.kind = &"ruin"
		s.scorched = true
	elif cond_str == "rebuilt":
		s.kind = &"rebuilt"
		s.era = maxi(1, s.era)
		s.scorched = true
	elif cond_str in ["new", "worn"]:
		s.kind = &"standing"
		if cond_str == "worn":
			s.worn = true
	elif ruined or burned_open:
		s.kind = &"ruin"
	elif s.rebuilt_n > 0:
		s.kind = &"rebuilt"
		s.era = maxi(1, s.era)
		s.scorched = true
	var built := int(b.get("built", tick_now))
	s.age_years = maxi(0, (tick_now - built) / 518400)     # 24 h x 360 d x 60 ticks/h (SIM_CONTRACT §2)
	return s


static func from_dict(d: Dictionary) -> BuildingState:
	var s := BuildingState.new()
	if d.is_empty():
		return s
	s.kind = StringName(str(d.get("kind", "standing")))
	s.expanded = bool(d.get("expanded", false))
	s.abandoned = bool(d.get("abandoned", false))
	s.worn = bool(d.get("worn", false))
	s.scorched = bool(d.get("scorched", false))
	s.converted = bool(d.get("converted", false))
	s.burned_n = int(d.get("burned_n", 0))
	s.rebuilt_n = int(d.get("rebuilt_n", 0))
	s.era = int(d.get("era", 0))
	s.age_years = int(d.get("age_years", 0))
	s.last_change = str(d.get("last_change", ""))
	return s


func condition_name() -> StringName:
	match kind:
		&"cleared":
			return &"cleared"
		&"ruin":
			return &"ruined"
		&"rebuilt":
			return &"rebuilt"
	return &"worn" if (abandoned or worn) else &"new"


func to_dict() -> Dictionary:
	return {kind = kind, expanded = expanded, abandoned = abandoned, worn = worn, scorched = scorched,
			converted = converted, burned_n = burned_n, rebuilt_n = rebuilt_n, era = era,
			age_years = age_years, last_change = last_change}
