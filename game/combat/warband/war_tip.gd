class_name WarTip
extends RefCounted
## How far one player can tip a battle of the realm's hosts (VISION 2.1: bounded by standing; the owner's "you
## matter, and so does everyone else"). An instanced battle (ValleyBattle) is a slice of two Chronicle hosts; the
## slice's result goes back to the Chronicle (OP_P_BATTLE) and moves both whole hosts. Without a bound a captain
## with twenty hired swords would decide every war they walk into. So:
##
##   standing   1..4, a GDScript mirror of the Chronicle's deed_standing (chronicle/src/players.cpp): 1 + fame (0..1)
##              + 2 when the player rules their realm, else + 1 for an office or a seat that may issue directives
##              (Chronicle.directive_check `station`) + wealth / 2000 (at most 0.5). The Chronicle's term for the
##              notables who think well of the player is not exposed to GDScript and is left out (the mirror reads low,
##              never high).
##   cap        the enemy losses the player and their band caused count in the slice sent to the Chronicle only up to
##              ceil(cap_frac x the enemy's slice), cap_frac = min(war_tip.max_frac, war_tip.per_standing x standing)
##              x mult (data/combat/warband.json `war_tip`; a host may override mult with `player.war_tip_mult`).
##   outcome    a slice the player's side "won" only by kills above the cap (the enemy's counted losses fall short of
##              the rout share) is sent undecided: the Chronicle names the side that lost the smaller share and nobody
##              retreats (apply.cpp apply_player_battle). Kills by the realm's own soldiers always count in full.
## The loop back is the Chronicle's own: losses and morale by its rule. Disruptable: fame, office and wealth move the
## cap; the knob turns it off. Draws: none.

const OVERRIDE_KEY := "player.war_tip_mult"


static func doc() -> Dictionary:
	return WarBandData.doc().get("war_tip", {})


static func mult(session: Object) -> float:
	if session != null:
		var gs: Variant = session.get(&"game_session")
		if gs is Object and gs != null:
			var ov: Variant = (gs as Object).get(&"config_overrides")
			if ov is Dictionary and (ov as Dictionary).has(OVERRIDE_KEY):
				var v: Variant = (ov as Dictionary)[OVERRIDE_KEY]
				if (v is int or v is float) and not (v is bool):
					return clampf(float(v), 0.0, 4.0)
	return clampf(float(doc().get("mult", 1.0)), 0.0, 4.0)


## The player's standing (1..4) as the Chronicle would weigh their deeds; see the class notes.
static func standing(session: Object, person_id: int) -> float:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	if ch == null or person_id == 0:
		return 1.0
	var st := 1.0
	var chk: Dictionary = ch.call(&"directive_check", person_id, 1, 0)
	st += clampf(float(chk.get("fame", 0.0)), 0.0, 1.0)
	var realm := int(chk.get("faction", 0))
	var rules := false
	if realm != 0:
		for r_v: Variant in ch.call(&"get_realms"):
			if int((r_v as Dictionary).get("id", 0)) == realm:
				rules = int((r_v as Dictionary).get("leader", 0)) == person_id
	if rules:
		st += 2.0
	elif bool(chk.get("station", false)) or bool(chk.get("officer", false)):
		st += 1.0
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("person", 0)) == person_id:
			st += minf(0.5, maxf(0.0, float(row.get("wealth", 0.0))) / 2000.0)
	return clampf(st, 1.0, 4.0)


static func cap_frac(session: Object, standing_v: float) -> float:
	var d := doc()
	return clampf(minf(float(d.get("max_frac", 0.4)), float(d.get("per_standing", 0.1)) * standing_v) * mult(session), 0.0, 1.0)


## Bounds a closing slice. `n_theirs`/`lost_theirs`: the enemy's slice and its losses (dead or fled); `by_player`: how
## many of those the player and their band killed; `outcome` RealmBattle.OUT_*; `rout_share` the share of a slice that
## breaks a side. Returns {outcome, lost_theirs (counted), cap, excess, standing, cap_frac, capped (bool)}.
static func bound(session: Object, person_id: int, n_theirs: int, lost_theirs: int, by_player: int, outcome: int, rout_share: float) -> Dictionary:
	var stg := standing(session, person_id)
	var cf := cap_frac(session, stg)
	var cap := ceili(cf * float(n_theirs) - 0.0001) if cf > 0.0 else 0
	var excess := maxi(0, by_player - cap)
	var counted := maxi(0, lost_theirs - excess)
	var out := outcome
	var capped := false
	if outcome == RealmBattle.OUT_OURS and excess > 0 and float(counted) < rout_share * float(n_theirs):
		out = RealmBattle.OUT_UNDECIDED
		capped = true
	return {"outcome": out, "lost_theirs": counted, "cap": cap, "excess": excess, "standing": stg, "cap_frac": cf,
		"capped": capped, "by_player": by_player, "raw_outcome": outcome, "raw_lost_theirs": lost_theirs}
