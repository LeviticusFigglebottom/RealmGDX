extends SkHooks
## Cloud SK: the might skills' uses in the walked valley (learning by doing). See docs/cloud/sk/DESIGN.md and
## docs/cloud/sk/reach/might.md.
##
## Every counted blow already teaches its family through the bridge (WeaponSkills.use_recorded -> "weapon_hit:<family>",
## ValleySkillBookLife: the anti-cheese rules hold, a post teaches a trained hand nothing). This module adds the two
## things a fighter learns most from, each bounded per day (the counters live only in memory: a load starts them over,
## which at worst gives one more day's small allowance):
##   - a won spar (ValleyCombatEncounters.spar_completed, result player_victory) with the weapon in hand:
##     "spar_won:<family>", at most SPAR_PER_DAY a day;
##   - a timed parry of a real blow (parry_triggered, the local player's own body) with the weapon in hand:
##     "parry:<family>", at most PARRY_PER_DAY a day.
## The weapon in hand is resolved as the consumers resolve it (SkWeaponFx.family_in_hand).

const ATTRIBUTE := "might"
const TICKS_PER_DAY := 1440
const SPAR_PER_DAY := 3
const PARRY_PER_DAY := 25

## family -> source id (each id is named here: lint ST10).
const SPAR_SOURCE := {"blade": "spar_won:blade", "heavy": "spar_won:heavy", "polearm": "spar_won:polearm"}
const PARRY_SOURCE := {"blade": "parry:blade", "heavy": "parry:heavy", "polearm": "parry:polearm"}

var counts: Dictionary = {}           # "<kind>:<day>" -> uses counted that day
var last_use: Dictionary = {}         # the last use's result (tests)
var _enc: Object = null


func _on_bind() -> void:
	counts.clear()
	_connect_encounters()


func _on_unbind() -> void:
	if _enc != null and is_instance_valid(_enc):
		if _enc.is_connected(&"spar_completed", _on_spar_completed):
			_enc.disconnect(&"spar_completed", _on_spar_completed)
		if _enc.is_connected(&"parry_triggered", _on_parry):
			_enc.disconnect(&"parry_triggered", _on_parry)
	_enc = null


## The encounters may be built after the bind (a valley rebuild): connect when they appear.
func tick(_p_lv: Node, _dt: float) -> void:
	_connect_encounters()


func _connect_encounters() -> void:
	if book == null or lv == null or not is_instance_valid(lv):
		return
	var e: Object = lv.get(&"combat_encounters") as Object
	if e == null or not is_instance_valid(e) or e == _enc:
		return
	_on_unbind()
	_enc = e
	_enc.connect(&"spar_completed", _on_spar_completed)
	_enc.connect(&"parry_triggered", _on_parry)


func today() -> int:
	var s := session()
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	var t := int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0
	return t / TICKS_PER_DAY


## Counts one use of `kind` today; false when today's allowance is spent.
func _allow(kind: String, per_day: int) -> bool:
	var k := "%s:%d" % [kind, today()]
	var n := int(counts.get(k, 0))
	if n >= per_day:
		return false
	counts[k] = n + 1
	return true


func _on_spar_completed(info: Dictionary) -> void:
	if book == null or String(info.get("result", "")) != "player_victory":
		return
	var fam := SkWeaponFx.family_in_hand(lv, slot)
	if not SPAR_SOURCE.has(fam):
		return
	if not _allow("spar", SPAR_PER_DAY):
		last_use = {"ok": false, "reason": "day_cap", "source": String(SPAR_SOURCE[fam])}
		return
	last_use = use(String(SPAR_SOURCE[fam]))


func _on_parry(info: Dictionary) -> void:
	if book == null or int(info.get("target_slot", slot)) != slot:
		return
	var fam := SkWeaponFx.family_in_hand(lv, slot)
	if not PARRY_SOURCE.has(fam):
		return
	if not _allow("parry", PARRY_PER_DAY):
		last_use = {"ok": false, "reason": "day_cap", "source": String(PARRY_SOURCE[fam])}
		return
	last_use = use(String(PARRY_SOURCE[fam]))
