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
	var zzt := Time.get_ticks_usec()
	counts.clear()
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_bind:31")
	_connect_encounters()


func _on_unbind() -> void:
	var zzt := Time.get_ticks_usec()
	if _enc != null and is_instance_valid(_enc):
		if _enc.is_connected(&"spar_completed", _on_spar_completed):
			_enc.disconnect(&"spar_completed", _on_spar_completed)
		if _enc.is_connected(&"parry_triggered", _on_parry):
			_enc.disconnect(&"parry_triggered", _on_parry)
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_unbind:40")
	_enc = null


## The encounters may be built after the bind (a valley rebuild): connect when they appear.
func tick(_p_lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_connect_encounters()


func _connect_encounters() -> void:
	var zzt := Time.get_ticks_usec()
	if book == null or lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _connect_encounters:51")
	var e: Object = lv.get(&"combat_encounters") as Object
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _connect_encounters:52")
	if e == null or not is_instance_valid(e) or e == _enc:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _connect_encounters:54")
	_on_unbind()
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _connect_encounters:55")
	_enc = e
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _connect_encounters:56")
	_enc.connect(&"spar_completed", _on_spar_completed)
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _connect_encounters:57")
	_enc.connect(&"parry_triggered", _on_parry)


func today() -> int:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd today:62")
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd today:63")
	var t := int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd today:64")
	return t / TICKS_PER_DAY


## Counts one use of `kind` today; false when today's allowance is spent.
func _allow(kind: String, per_day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var k := "%s:%d" % [kind, today()]
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _allow:70")
	var n := int(counts.get(k, 0))
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _allow:71")
	if n >= per_day:
		return false
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _allow:73")
	counts[k] = n + 1
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _allow:74")
	return true


func _on_spar_completed(info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if book == null or String(info.get("result", "")) != "player_victory":
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_spar_completed:80")
	var fam := SkWeaponFx.family_in_hand(lv, slot)
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_spar_completed:81")
	if not SPAR_SOURCE.has(fam):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_spar_completed:83")
	if not _allow("spar", SPAR_PER_DAY):
		last_use = {"ok": false, "reason": "day_cap", "source": String(SPAR_SOURCE[fam])}
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_spar_completed:86")
	last_use = use(String(SPAR_SOURCE[fam]))


func _on_parry(info: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if book == null or int(info.get("target_slot", slot)) != slot:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_parry:92")
	var fam := SkWeaponFx.family_in_hand(lv, slot)
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_parry:93")
	if not PARRY_SOURCE.has(fam):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_parry:95")
	if not _allow("parry", PARRY_PER_DAY):
		last_use = {"ok": false, "reason": "day_cap", "source": String(PARRY_SOURCE[fam])}
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_might.gd _on_parry:98")
	last_use = use(String(PARRY_SOURCE[fam]))
