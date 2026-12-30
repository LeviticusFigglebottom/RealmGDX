class_name HorseVoice
extends Node
## Bramble's sounds and dust (lane prod-mount-b, docs/prod/mount-b/README.md). One per HorseBody, a child of it.
##
##   - Hoofbeats: one cue per footfall, on the gait's own beats (HorseBody.footfall, which fires on the stride phase
##     that also picks the `_a` / `_b` frame): four even beats at the walk, two at the trot, three at the canter and a
##     four-beat roll at the gallop. The cue is by the ground under that hoof: turf, dirt, stone (a road bed of
##     stone), wood (a bridge deck) or water; louder the faster she goes, a little quieter on soft turf.
##   - Breath: at the gallop one hard exhale per stride, on its first beat (a galloping horse breathes in step), a
##     softer one at the canter; a blown horse (stamina low) blows hard while she walks it off.
##   - A snort now and then while she stands near her rider; a neigh when she is whistled for (she answers from
##     where she is: it carries further than a hoof) and the first time her rider swings up in a session.
##   - Dust: at the canter and gallop a puff off the hind and fore beats (HoofDust), never on wet ground (rain,
##     mud, water) or a wooden deck.
## The ground, the wet, the listener and the bridge come from `ctx` (ValleyMounts: ground_kind, ground_wet,
## listener_pos, play_mount, dust); nothing here reaches for a singleton. No raw RNG (RealmRng for the snort's
## timing; cue variants rotate by count).

const HOOF_DB := {&"walk": -10.0, &"trot": -6.5, &"canter": -4.0, &"gallop": -2.0}
const HOOF_CUES := {
	&"turf": [&"hoof_turf_1", &"hoof_turf_2", &"hoof_turf_3"],
	&"dirt": [&"hoof_dirt_1", &"hoof_dirt_2", &"hoof_dirt_3"],
	&"stone": [&"hoof_stone_1", &"hoof_stone_2", &"hoof_stone_3"],
	&"wood": [&"hoof_wood_1", &"hoof_wood_2", &"hoof_wood_3"],
	&"water": [&"hoof_water_1", &"hoof_water_2", &"hoof_water_3"],
}
const BREATH_CUES: Array[StringName] = [&"horse_breath_1", &"horse_breath_2"]
const HOOF_REACH_M := 30.0
const NEIGH_REACH_M := 90.0
const SNORT_NEAR_M := 14.0
const BLOWN_BREATH_S := 1.35
const NICKER_NEAR_M := 4.5          # she nickers to her rider when he comes this near on foot ...
const NICKER_AWAY_M := 12.0         # ... after he has been this far away
## Where each beat's hoof is, in her frame (m): x across, z along (her nose is +z). By gait, beat order.
const HOOVES := {
	&"walk": [Vector3(-0.15, 0, -0.75), Vector3(-0.15, 0, 0.6), Vector3(0.15, 0, -0.75), Vector3(0.15, 0, 0.6)],
	&"trot": [Vector3(0.0, 0, -0.1), Vector3(0.0, 0, -0.1)],
	&"canter": [Vector3(0.15, 0, -0.75), Vector3(-0.1, 0, -0.1), Vector3(-0.15, 0, 0.6)],
	&"gallop": [Vector3(0.15, 0, -0.75), Vector3(-0.15, 0, -0.75), Vector3(0.15, 0, 0.6), Vector3(-0.15, 0, 0.6)],
}

var body: HorseBody = null
var ctx: Object = null
var _vm: ValleyMounts = null
var slot := 0
var world_seed := 1
## What was played, newest last (tests and the README's numbers read it): {cue, gait, beat, kind, wet, dust, t}.
var heard: Array[Dictionary] = []
var hoofbeats := 0
var breaths := 0
var dust_puffs := 0
var snorts := 0
var neighs := 0
var nickers := 0
var alarms := 0
var greeted := false                 # the first-mount neigh is once a session
var _clock := 0.0
var _idle_t := 0.0
var _next_snort := 11.0
var _blown_t := 0.0
var _away := false
var _neigh_due := -1.0
var _neigh_cue := &""
var _due: Array[Dictionary] = []     # hooves on their way out of the mud: {in_s, at, db}


func setup(hb: HorseBody, p_ctx: Object, p_slot: int, p_seed: int = 1) -> void:
	body = hb
	ctx = p_ctx
	_vm = p_ctx as ValleyMounts
	slot = p_slot
	world_seed = p_seed
	name = "Voice"
	if not hb.footfall.is_connected(_on_footfall):
		hb.footfall.connect(_on_footfall)
	if not hb.flinched.is_connected(_on_flinched):
		hb.flinched.connect(_on_flinched)


func _exit_tree() -> void:
	if body != null and is_instance_valid(body) and body.footfall.is_connected(_on_footfall):
		body.footfall.disconnect(_on_footfall)
		body.flinched.disconnect(_on_flinched)


## The hoof of `beat` at `gait`, on the ground, in the world.
func hoof_pos(beat: int, gait: StringName) -> Vector3:
	var arr: Array = HOOVES.get(gait, [Vector3.ZERO])
	var local: Vector3 = arr[clampi(beat, 0, arr.size() - 1)]
	var p := body.global_transform * local
	if body._step_vf != null:
		p.y = body._step_vf.surface_at(p.x, p.z)
	elif body.terrain != null:
		p.y = body.terrain.ground_y(p.x, p.z)
	return p


## The ground under `p` as a hoof hears it: turf, dirt, mud, stone, wood or water.
func ground_kind(p: Vector3) -> StringName:
	if body.water_depth > 0.05:
		return &"water"
	if _vm != null:
		return _vm.ground_kind(p, body.on_road)
	if ctx != null and ctx.has_method(&"ground_kind"):
		return StringName(ctx.call(&"ground_kind", p, body.on_road))
	return &"stone" if body.on_road else &"turf"


func _wet(p: Vector3, kind: StringName) -> bool:
	if kind == &"water":
		return true
	if _vm != null:
		return _vm.ground_wet(p, kind)
	return ctx != null and ctx.has_method(&"ground_wet") and bool(ctx.call(&"ground_wet", p, kind))


func _play(cue: StringName, p: Vector3, db: float, reach: float, pitch := 1.0) -> void:
	if _vm != null:
		_vm.play_mount(cue, p, slot, db, reach, pitch)
		return
	if ctx != null and ctx.has_method(&"play_mount"):
		ctx.call(&"play_mount", cue, p, slot, db, reach, pitch)


func _note(d: Dictionary) -> void:
	d["t"] = snappedf(_clock, 0.001)
	heard.append(d)
	if heard.size() > 96:
		heard.remove_at(0)


func _on_footfall(beat: int, gait: StringName) -> void:
	if body == null or not body._in_tree:
		return
	var p := hoof_pos(beat, gait)
	var kind := ground_kind(p)
	var wet := _wet(p, kind)
	hoofbeats += 1
	var cues: Variant = HOOF_CUES.get(kind)
	var cue: StringName = (cues as Array)[hoofbeats % 3] if cues is Array else StringName("hoof_%s_%d" % [kind, 1 + hoofbeats % 3])
	var db := float(HOOF_DB.get(gait, -6.0)) + (-2.5 if kind == &"turf" else 0.0)
	var lies: StringName = _vm.hoof_lies if _vm != null else (StringName(ctx.get(&"hoof_lies")) if ctx != null and ctx.get(&"hoof_lies") != null else &"")
	var own := cue_on(kind, lies, hoofbeats)
	if own != &"":
		cue = own
	_play(cue, p, db, HOOF_REACH_M, HEAVY_PITCH if own != &"" else 1.0)
	if kind == &"mud":
		if lies == WeatherActs.LIES_SLUSH:                                    # the water that stands in it
			_play(StringName("hoof_water_%d" % (1 + hoofbeats % 3)), p, db + SLUSH_DB, HOOF_REACH_M)
		elif not fast_gait(gait) or beat == 0:                                # ... and is drawn out again; at speed one hears one in a stride
			_due.append({"in_s": PULL_AFTER_S, "at": p, "db": db + PULL_DB, "n": 1 + hoofbeats % 4})
	var puffed := 0
	var fast := gait == &"canter" or gait == &"gallop"
	var bf := Vector3.ZERO
	var has_bf := false
	if fast and not wet and (beat == 0 or beat == 2) and (kind == &"dirt" or kind == &"stone" or kind == &"turf"):
		var dust: Variant = _vm.dust_node if _vm != null else (ctx.call(&"dust") if (ctx != null and ctx.has_method(&"dust")) else null)
		if dust is HoofDust:
			bf = Vector3(sin(body.heading), 0.0, cos(body.heading))
			has_bf = true
			var strength := clampf(absf(body.speed) / maxf(MountData._speed[4], 0.1), 0.4, 1.2)
			puffed = (dust as HoofDust).puff(p, -bf, kind, strength)
			if puffed > 0:
				dust_puffs += 1
	_note({"cue": String(cue), "gait": String(gait), "beat": beat, "kind": String(kind), "wet": wet, "dust": puffed,
		"frame": body._frame, "phase": snappedf(fposmod(body._phase, 1.0), 0.001)})
	if beat == 0 and fast:
		breaths += 1
		var bcue: StringName = BREATH_CUES[breaths % 2]
		if not has_bf:
			bf = Vector3(sin(body.heading), 0.0, cos(body.heading))
		_play(bcue, body.global_position + bf * 1.3 + Vector3(0.0, 1.6, 0.0), -3.0 if gait == &"gallop" or body.winded else -9.0, HOOF_REACH_M)
		_note({"cue": String(bcue), "gait": String(gait), "beat": beat})


const HEAVY_PITCH := 0.82            # a man's heavy step, for a hoof with a horse's weight on it
const SLUSH_DB := -7.0
const PULL_AFTER_S := 0.16           # so long after a hoof comes down the one before it leaves the mud
const PULL_DB := 2.0


static func fast_gait(gait: StringName) -> bool:
	return gait == &"canter" or gait == &"gallop"


## What a hoof is heard as where the weather lies on the ground (cloud WE): it sinks into mud, it crushes snow and slush. &"" elsewhere: HOOF_CUES.
static func cue_on(kind: StringName, lies: StringName, n: int) -> StringName:
	if kind == &"mud":
		return StringName("pe_step_%s_heavy_%d" % ["snow" if lies == WeatherActs.LIES_SLUSH else "mud", 1 + n % 4])
	return StringName("pe_step_snow_heavy_%d" % (1 + n % 4)) if kind == &"turf" and lies == WeatherActs.LIES_SNOW else &""


## She answers her rider: `kind` &"call" (whistled for: the long neigh, after a breath) or &"mount" (the first time
## her rider swings up this session: a short greeting). Returns whether one is coming.
func neigh(kind: StringName) -> bool:
	if kind == &"mount":
		if greeted:
			return false
		greeted = true
	_neigh_cue = &"horse_neigh_1" if kind == &"call" else &"horse_neigh_2"
	_neigh_due = 0.45 if kind == &"call" else 0.02 if kind == &"hurt" else 0.25
	return true


const FLINCH_EVERY_S := 1.6
var _flinched_at := -10.0


## A blow on her or her rider: she blows and squeals, not at every one of them.
func _on_flinched(hard: bool) -> void:
	if _clock - _flinched_at < FLINCH_EVERY_S:
		return
	_flinched_at = _clock
	if hard:
		neigh(&"hurt")
	else:
		alarm()


## Something near has frightened her (a wolf's howl, a fight beside her): one hard blow through the nose.
func alarm() -> void:
	alarms += 1
	_play(&"horse_alarm_1", body.global_position + body.forward() * 1.3 + Vector3(0.0, 1.7, 0.0), -6.0, 40.0)
	_note({"cue": "horse_alarm_1", "gait": String(body.gait)})


func _process(dt: float) -> void:
	if body == null or not is_instance_valid(body):
		return
	_clock += dt
	for i in range(_due.size() - 1, -1, -1):
		_due[i]["in_s"] = float(_due[i]["in_s"]) - dt
		if float(_due[i]["in_s"]) <= 0.0:
			var u: Dictionary = _due.pop_at(i)
			var pull := StringName("pe_pull_mud_%d" % int(u["n"]))
			_play(pull, u["at"], float(u["db"]), HOOF_REACH_M, HEAVY_PITCH)
			_note({"cue": String(pull), "gait": String(body.gait), "kind": "mud"})
	if _neigh_due >= 0.0:
		_neigh_due -= dt
		if _neigh_due < 0.0:
			neighs += 1
			var hp := body.global_position + body.forward() * 1.3 + Vector3(0.0, 1.9, 0.0)
			_play(_neigh_cue, hp, 0.0, NEIGH_REACH_M, 1.0)
			body.express("neigh")
			_note({"cue": String(_neigh_cue), "gait": String(body.gait)})
	var standing := (body.mode == &"idle" or body.mode == &"stabled") and absf(body.speed) < 0.05
	# Blown (or nearly): she blows hard while she walks it off. Not in her stall: she is rubbed down there.
	var winded := body.blown or body.winded or body.stamina < 20.0
	if winded and body.mode != &"stabled" and (body.gait == &"halt" or body.gait == &"walk" or body.gait == &"trot"):
		_blown_t += dt
		if _blown_t >= BLOWN_BREATH_S:
			_blown_t = 0.0
			breaths += 1
			var bcue := StringName("horse_breath_%d" % (1 + breaths % 2))
			_play(bcue, body.global_position + body.forward() * 1.3 + Vector3(0.0, 1.5, 0.0), -6.0, HOOF_REACH_M, 0.92)
			_note({"cue": String(bcue), "gait": String(body.gait), "blown": true})
	else:
		_blown_t = 0.0
	if not standing:
		_idle_t = 0.0
		return
	_idle_t += dt
	var at: Variant = ctx.call(&"listener_pos") if (ctx != null and ctx.has_method(&"listener_pos")) else null
	if at is Vector3 and (at as Vector3).is_finite():
		var gap := (at as Vector3).distance_to(body.global_position)
		if gap > NICKER_AWAY_M:
			_away = true
		elif gap < NICKER_NEAR_M and _away:
			_away = false
			nickers += 1
			_idle_t = 0.0
			_play(StringName("horse_nicker_%d" % (1 + nickers % 2)), body.global_position + body.forward() * 1.3 + Vector3(0.0, 1.6, 0.0), -10.0, 20.0)
			_note({"cue": "horse_nicker", "gait": "halt"})
			return
	if _idle_t < _next_snort:
		return
	_idle_t = 0.0
	_next_snort = 9.0 + 14.0 * RealmRng.draw_f01(world_seed, 0x4B0 + slot, RealmRng.STREAM_CNT_TEXT, RealmRng.hash_string("horse_snort"), snorts)
	var lp: Variant = ctx.call(&"listener_pos") if (ctx != null and ctx.has_method(&"listener_pos")) else null
	if lp is Vector3 and (lp as Vector3).distance_to(body.global_position) <= SNORT_NEAR_M:
		snorts += 1
		body.express("shake")
		_play(&"horse_snort_1", body.global_position + body.forward() * 1.3 + Vector3(0.0, 1.5, 0.0), -5.0, 20.0)
		_note({"cue": "horse_snort_1", "gait": "halt"})
