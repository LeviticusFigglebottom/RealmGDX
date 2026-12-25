extends SkHooks
## Cloud SK: the finesse skills' uses in the walked valley (learning by doing). See docs/cloud/sk/DESIGN.md.
##
##   short, ranged  "weapon_hit:short", "weapon_hit:ranged": every counted blow with a short blade and every arrow
##                  that strikes, through WeaponSkills.use_recorded (the bridge, ValleySkillBookLife; the anti-cheese
##                  rules hold: a post teaches a trained hand nothing).
##   riding         "riding:ride": metres ridden in the saddle, polled from the player's body while ValleyMounts says
##                  he is mounted (canter and gallop count whole, walk and trot half; a step over RIDE_JUMP_M in one
##                  tick is a load or a teleport and counts nothing; RIDE_DAY_M a day). Told every RIDE_STEP_M.
##                  "riding:strike": a blow from the saddle that lands (ValleySaddle.struck), STRIKES_DAY a day.
## Holds no saved state: the day's budget starts again after a load (a few hundred metres at most).

const ATTRIBUTE := "finesse"
const RIDE_STEP_M := 25.0
const RIDE_JUMP_M := 8.0
const RIDE_DAY_M := 4000.0
const STRIKES_DAY := 30

var ridden_m := 0.0                  # metres counted today (after the gait's weight)
var strikes_today := 0
var _day := -1
var _bank := 0.0
var _last_pos := Vector3.INF
var _saddle: Object = null


func _on_bind() -> void:
	_last_pos = Vector3.INF
	_bank = 0.0


func _on_unbind() -> void:
	if _saddle != null and is_instance_valid(_saddle) and _saddle.is_connected(&"struck", _on_struck):
		_saddle.disconnect(&"struck", _on_struck)
	_saddle = null


func _today() -> int:
	var s := session()
	return int(s.surfaces.world_hour) / 24 if s != null and s.surfaces != null else 0


func _roll_day() -> void:
	var d := _today()
	if d != _day:
		_day = d
		ridden_m = 0.0
		strikes_today = 0


func _bind_saddle() -> void:
	var sd: Object = ValleySaddle.find(lv)
	if sd == _saddle:
		return
	_on_unbind()
	_saddle = sd
	if sd != null:
		sd.connect(&"struck", _on_struck)


func tick(p_lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if p_lv != lv or book == null:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_finesse.gd tick:64")
	_roll_day()
	zzt = LoadTrace.zz(zzt, "sk_hooks_finesse.gd tick:65")
	_bind_saddle()
	zzt = LoadTrace.zz(zzt, "sk_hooks_finesse.gd tick:66")
	var vm := lv.get_node_or_null(ValleyMounts.NODE_NAME) as ValleyMounts
	zzt = LoadTrace.zz(zzt, "sk_hooks_finesse.gd tick:67")
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "sk_hooks_finesse.gd tick:68")
	if vm == null or a == null or not is_instance_valid(a) or not vm.is_mounted(slot):
		_last_pos = Vector3.INF
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_finesse.gd tick:71")
	var p := a.global_position
	zzt = LoadTrace.zz(zzt, "sk_hooks_finesse.gd tick:72")
	if _last_pos.is_finite():
		var step := Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length()
		if step <= RIDE_JUMP_M:
			var hb := vm.body(slot, String(vm.riding.get(slot, "bramble")))
			var w := 1.0 if hb != null and hb.gait in [&"canter", &"gallop"] else 0.5
			var m := minf(step * w, maxf(0.0, RIDE_DAY_M - ridden_m))
			ridden_m += m
			_bank += m
			if _bank >= RIDE_STEP_M:
				use("riding:ride", _bank)
				_bank = 0.0
	zzt = LoadTrace.zz(zzt, "sk_hooks_finesse.gd tick:83")
	_last_pos = p


func _on_struck(p_slot: int, result: Dictionary) -> void:
	if p_slot != slot or not bool(result.get("hit", false)):
		return
	_roll_day()
	if strikes_today >= STRIKES_DAY:
		return
	strikes_today += 1
	use("riding:strike")
