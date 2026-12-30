extends SkHooks
## Cloud SK: the grit skills' uses in the walked valley (learning by doing). See docs/cloud/sk/DESIGN.md.
##
##  unarmed    the bridge feeds it (WeaponSkills.use_recorded -> "weapon_hit:unarmed"); nothing here.
##  athletics  the player's own body, polled every tick: metres walked, run at a sprint and swum on foot (a step
##             longer than TELEPORT_M in one poll is a teleport, a trip or a load, not a stride; nothing in the saddle,
##             sitting or down), metres climbed by foot or by hand (RigActor stepped_m / hauled_m), hard landings walked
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
## What a metre up is worth: by hand (a mantle of half a metre counts one) and on the feet (a stair's step a quarter of
## that). In metres, for how many steps a stair takes hangs on the frames a second (SPEC_LEDGER S08).
const HAND_CLIMB_PER_M := 2.0
const FOOT_CLIMB_PER_M := 1.3
const CLIMB_FLUSH := 0.5          # gathered before it is counted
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
var _climbed := -1.0
static var planted_by_steps := false      # the planted fault of test_sk_climb: the climbing counted by the step, as it was
var _breath_set := false


func _on_bind() -> void:
	on_command(&"day_labour", _on_labour)
	on_sim(&"station_craft", _on_craft)
	# A repair teaches engineering only (sk_hooks_wits.gd repair_mend): one act, one skill.


func _on_unbind() -> void:
	if _actor != null and is_instance_valid(_actor) and _actor.landed.is_connected(_on_landed):
		_actor.landed.disconnect(_on_landed)
	_actor = null


# ------------------------------------------------------------------ the day's caps

func _world_day() -> int:
	var s := session()
	return int(s.surfaces.world_hour) / 24 if s != null and s.surfaces != null else 0


## Counts `amount` of `source` within its day cap; returns the amount still allowed (0 when spent).
func _allow(source: String, amount: float) -> float:
	var d := _world_day()
	if d != _day:
		_day = d
		_today.clear()
	var cap := float(DAY_CAP.get(source, INF))
	var room := maxf(0.0, cap - float(_today.get(source, 0.0)))
	var got := minf(maxf(0.0, amount), room)
	_today[source] = float(_today.get(source, 0.0)) + got
	return got


func _count(source: String, amount: float) -> Dictionary:
	var got := _allow(source, amount)
	if got <= 0.0:
		last_uses[source] = {"ok": false, "reason": "day_cap", "source": source}
		return last_uses[source]
	var res := use(source, got)
	last_uses[source] = res
	return res


func counted_today(source: String) -> float:
	return float(_today.get(source, 0.0)) if _day == _world_day() else 0.0


# ------------------------------------------------------------------ smithing

func _on_labour(rec: Dictionary) -> void:
	if String((rec.get("args", {}) as Dictionary).get("workplace", "")) == "smithy":
		_count("smithing:shift", 1.0)


func _on_craft(_cmd: GameCommand, res: Dictionary) -> void:
	# A finished piece only (a hand-worked loop's heats and strikes come back without an item).
	if bool(res.get("ok", false)) and String(res.get("station", "")) == "forge" and int(res.get("item_id", 0)) != 0:
		_count("smithing:craft", 1.0 + 2.0 * clampf(float(res.get("quality01", 0.0)), 0.0, 1.0))


# ------------------------------------------------------------------ athletics: the body, polled

func tick(p_lv: Node, _dt: float) -> void:
	var a := p_lv.get(&"player_actor") as RigActor if p_lv != null else null
	if a == null or not is_instance_valid(a) or book == null:
		return
	if a != _actor:
		if _actor != null and is_instance_valid(_actor) and _actor.landed.is_connected(_on_landed):
			_actor.landed.disconnect(_on_landed)
		_actor = a
		a.landed.connect(_on_landed)
		_prev = Vector3.INF
		_climbed = -1.0
	apply_body(a)
	_stride(a)


func _on_foot(a: RigActor) -> bool:
	return not a.is_riding() and a.sitting == &"" and not a.is_down()


func _stride(a: RigActor) -> void:
	var pos := a.global_position
	var prev := _prev
	_prev = pos
	var up := HAND_CLIMB_PER_M * a.hauled_m + FOOT_CLIMB_PER_M * a.stepped_m
	if planted_by_steps:
		up = float(a.air_steps) + 0.25 * float(a.ground_steps)
	var climbed := up - _climbed if _climbed >= 0.0 else 0.0
	_climbed = up
	if not prev.is_finite() or not _on_foot(a):
		return
	if climbed > 0.0:
		_acc["stride:climb"] = float(_acc.get("stride:climb", 0.0)) + climbed
		if float(_acc["stride:climb"]) >= CLIMB_FLUSH:
			_count("stride:climb", float(_acc["stride:climb"]))
			_acc["stride:climb"] = 0.0
	var step := Vector2(pos.x - prev.x, pos.z - prev.z).length()
	if step <= 0.01 or step >= TELEPORT_M:
		return
	var kind := "stride:walk"
	if a.is_swimming:
		kind = "stride:swim"
	elif a.sprint and step / ValleySkillBookLife.TICK_S >= RUN_MIN_MPS:
		kind = "stride:run"
	_acc[kind] = float(_acc.get(kind, 0.0)) + step
	if float(_acc[kind]) >= FLUSH_M:
		var m := float(_acc[kind])
		_acc[kind] = 0.0
		_count(kind, m)


func _on_landed(impact: float, fall_speed: float) -> void:
	if _actor == null or not is_instance_valid(_actor) or fall_speed < FALL_MIN_MPS or not _on_foot(_actor) or _actor.is_swimming:
		return
	_count("stride:fall", clampf(impact, 0.0, 1.0))


# ------------------------------------------------------------------ athletics: the perks on the body

## The athletics perks the body feels ({} with none chosen): RigActor.athletic_mods.
static func body_mods(b: SkillBook, player_slot: int) -> Dictionary:
	var out := {}
	if b == null:
		return out
	for k: String in BODY_KEYS:
		var v := b.fx(player_slot, "athletics." + k)
		if not is_equal_approx(v, 1.0):
			out[k] = v
	if b.fx(player_slot, "athletics.act_climb") >= 1.0:
		out["climb"] = true                 # cloud SK act: RigActor._step_up
	return out


## Puts the perks on the player's body and the swimmer's breath in SwimController (identity leaves both untouched).
func apply_body(a: RigActor) -> void:
	var mods := body_mods(book, slot)
	if a.athletic_mods != mods:
		a.athletic_mods = mods
	var mult := book.fx(slot, "athletics.breath_mult")
	var sc := a.swim_controller
	if sc == null or (is_equal_approx(mult, 1.0) and not _breath_set):
		return
	var st := sc.ensure_slot(SwimController.actor_key(a.slot, a.actor_id))
	if st.is_empty():
		return
	var want := SwimController.MAX_BREATH * mult
	if not is_equal_approx(float(st.get("max_breath", SwimController.MAX_BREATH)), want):
		st["max_breath"] = want
		st["breath"] = minf(float(st.get("breath", want)), want)
	_breath_set = not is_equal_approx(mult, 1.0)
