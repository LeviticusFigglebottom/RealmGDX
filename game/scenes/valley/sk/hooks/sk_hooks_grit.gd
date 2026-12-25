extends SkHooks
## Cloud SK: the grit skills' uses in the walked valley (learning by doing). See docs/cloud/sk/DESIGN.md.
##
##  unarmed    the bridge feeds it (WeaponSkills.use_recorded -> "weapon_hit:unarmed"); nothing here.
##  athletics  the player's own body, polled every tick: metres walked, run at a sprint and swum on foot (a step
##             longer than TELEPORT_M in one poll is a teleport, a trip or a load, not a stride; nothing in the saddle,
##             sitting or down), ledges climbed or mantled (RigActor ground_steps / air_steps), hard landings walked
##             away from (RigActor.landed faster than a jump lands). Every kind is capped a world day (DAY_CAP).
##  smithing   a shift at the smithy's forge (ValleySurfaces day_labour), a piece made at the forge (StationCraft
##             station_craft); capped a day. (Repairs teach engineering: sk_hooks_wits.gd.)
##
## It also puts the athletics perks on the player's body each tick (`body_mods` -> RigActor.athletic_mods, read in
## RigActor._move / tick) and keeps the swimmer's breath (SwimController max_breath x "athletics.breath_mult").
## No saved state: the day counters restart with a load (a load cannot add XP: the book is restored with it).

const ATTRIBUTE := "grit"

const TELEPORT_M := 20.0          # one poll's step longer than this is a teleport (as wayside_life.gd)
const FLUSH_M := 5.0              # metres gathered before they are counted
const RUN_MIN_MPS := 3.4          # faster than a walk (RigActor.WALK 2.8): a sprint really run
const FALL_MIN_MPS := 7.0         # a jump lands at about RigActor.JUMP_V (3.6 m/s); this is a drop of 2.5 m or more
const GROUND_STEP_SHARE := 0.25   # a step up a stair counts a quarter of a mantle
## Uses counted a world day, per source (metres for the strides; pieces, shifts, mends, climbs, falls otherwise).
const DAY_CAP := {
	"stride:walk": 3000.0, "stride:run": 2000.0, "stride:swim": 800.0, "stride:climb": 60.0, "stride:fall": 10.0,
	"smithing:shift": 2.0, "smithing:craft": 8.0,
}
const BODY_KEYS: Array[String] = ["sprint_mult", "wind_mult", "swim_mult", "land_mult"]

var last_uses: Dictionary = {}    # source -> last use() result (tests read it)
var _day := -1
var _today: Dictionary = {}       # source -> amount counted today
var _acc: Dictionary = {}         # stride source -> metres not yet counted
var _actor: RigActor = null
var _prev := Vector3.INF
var _steps := -1.0
var _breath_set := false


func _on_bind() -> void:
	var zzt := Time.get_ticks_usec()
	on_command(&"day_labour", _on_labour)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _on_bind:42")
	on_sim(&"station_craft", _on_craft)
	# A repair teaches engineering only (sk_hooks_wits.gd repair_mend): one act, one skill.


func _on_unbind() -> void:
	var zzt := Time.get_ticks_usec()
	if _actor != null and is_instance_valid(_actor) and _actor.landed.is_connected(_on_landed):
		_actor.landed.disconnect(_on_landed)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _on_unbind:49")
	_actor = null


# ------------------------------------------------------------------ the day's caps

func _world_day() -> int:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _world_day:56")
	return int(s.surfaces.world_hour) / 24 if s != null and s.surfaces != null else 0


## Counts `amount` of `source` within its day cap; returns the amount still allowed (0 when spent).
func _allow(source: String, amount: float) -> float:
	var zzt := Time.get_ticks_usec()
	var d := _world_day()
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _allow:62")
	if d != _day:
		_day = d
		_today.clear()
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _allow:65")
	var cap := float(DAY_CAP.get(source, INF))
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _allow:66")
	var room := maxf(0.0, cap - float(_today.get(source, 0.0)))
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _allow:67")
	var got := minf(maxf(0.0, amount), room)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _allow:68")
	_today[source] = float(_today.get(source, 0.0)) + got
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _allow:69")
	return got


func _count(source: String, amount: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var got := _allow(source, amount)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _count:74")
	if got <= 0.0:
		last_uses[source] = {"ok": false, "reason": "day_cap", "source": source}
		return last_uses[source]
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _count:77")
	var res := use(source, got)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _count:78")
	last_uses[source] = res
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _count:79")
	return res


func counted_today(source: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float(_today.get(source, 0.0)) if _day == _world_day() else 0.0


# ------------------------------------------------------------------ smithing

func _on_labour(rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if String((rec.get("args", {}) as Dictionary).get("workplace", "")) == "smithy":
		_count("smithing:shift", 1.0)


func _on_craft(_cmd: GameCommand, res: Dictionary) -> void:
	# A finished piece only (a hand-worked loop's heats and strikes come back without an item).
	var zzt := Time.get_ticks_usec()
	if bool(res.get("ok", false)) and String(res.get("station", "")) == "forge" and int(res.get("item_id", 0)) != 0:
		_count("smithing:craft", 1.0 + 2.0 * clampf(float(res.get("quality01", 0.0)), 0.0, 1.0))


# ------------------------------------------------------------------ athletics: the body, polled

func tick(p_lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := p_lv.get(&"player_actor") as RigActor if p_lv != null else null
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd tick:103")
	if a == null or not is_instance_valid(a) or book == null:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd tick:105")
	if a != _actor:
		if _actor != null and is_instance_valid(_actor) and _actor.landed.is_connected(_on_landed):
			_actor.landed.disconnect(_on_landed)
		_actor = a
		a.landed.connect(_on_landed)
		_prev = Vector3.INF
		_steps = -1.0
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd tick:112")
	apply_body(a)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd tick:113")
	_stride(a)


func _on_foot(a: RigActor) -> bool:
	var zzt := Time.get_ticks_usec()
	return not a.is_riding() and a.sitting == &"" and not a.is_down()


func _stride(a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	var pos := a.global_position
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:122")
	var prev := _prev
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:123")
	_prev = pos
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:124")
	var steps := float(a.air_steps) + GROUND_STEP_SHARE * float(a.ground_steps)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:125")
	var climbed := steps - _steps if _steps >= 0.0 else 0.0
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:126")
	_steps = steps
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:127")
	if not prev.is_finite() or not _on_foot(a):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:129")
	if climbed > 0.0:
		_count("stride:climb", climbed)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:131")
	var step := Vector2(pos.x - prev.x, pos.z - prev.z).length()
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:132")
	if step <= 0.01 or step >= TELEPORT_M:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:134")
	var kind := "stride:walk"
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:135")
	if a.is_swimming:
		kind = "stride:swim"
	elif a.sprint and step / ValleySkillBookLife.TICK_S >= RUN_MIN_MPS:
		kind = "stride:run"
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:139")
	_acc[kind] = float(_acc.get(kind, 0.0)) + step
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _stride:140")
	if float(_acc[kind]) >= FLUSH_M:
		var m := float(_acc[kind])
		_acc[kind] = 0.0
		_count(kind, m)


func _on_landed(impact: float, fall_speed: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _actor == null or not is_instance_valid(_actor) or fall_speed < FALL_MIN_MPS or not _on_foot(_actor) or _actor.is_swimming:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd _on_landed:149")
	_count("stride:fall", clampf(impact, 0.0, 1.0))


# ------------------------------------------------------------------ athletics: the perks on the body

## The athletics perks the body feels ({} with none chosen): RigActor.athletic_mods.
static func body_mods(b: SkillBook, player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd body_mods:157")
	if b == null:
		return out
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd body_mods:159")
	for k: String in BODY_KEYS:
		var v := b.fx(player_slot, "athletics." + k)
		if not is_equal_approx(v, 1.0):
			out[k] = v
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd body_mods:163")
	if b.fx(player_slot, "athletics.act_climb") >= 1.0:
		out["climb"] = true                 # cloud SK act: RigActor._step_up
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd body_mods:165")
	return out


## Puts the perks on the player's body and the swimmer's breath in SwimController (identity leaves both untouched).
func apply_body(a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	var mods := body_mods(book, slot)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd apply_body:171")
	if a.athletic_mods != mods:
		a.athletic_mods = mods
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd apply_body:173")
	var mult := book.fx(slot, "athletics.breath_mult")
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd apply_body:174")
	var sc := a.swim_controller
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd apply_body:175")
	if sc == null or (is_equal_approx(mult, 1.0) and not _breath_set):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd apply_body:177")
	var st := sc.ensure_slot(SwimController.actor_key(a.slot, a.actor_id))
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd apply_body:178")
	if st.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd apply_body:180")
	var want := SwimController.MAX_BREATH * mult
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd apply_body:181")
	if not is_equal_approx(float(st.get("max_breath", SwimController.MAX_BREATH)), want):
		st["max_breath"] = want
		st["breath"] = minf(float(st.get("breath", want)), want)
	zzt = LoadTrace.zz(zzt, "sk_hooks_grit.gd apply_body:184")
	_breath_set = not is_equal_approx(mult, 1.0)
