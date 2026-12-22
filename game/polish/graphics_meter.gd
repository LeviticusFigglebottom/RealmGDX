class_name GraphicsMeter
extends Node
## Watches what drawing costs while the game is played (one under the valley, `mount`):
##   - the first run's measurement: once the valley has settled, three seconds of frames say whether the detected
##     graphics fit; it steps down or up a rung at a time (GraphicsAuto.verdict) and keeps the answer;
##   - the adaptive resolution: when the player (or the preset) has it on, the 3D picture's scale follows the card's
##     load between ADAPT_FLOOR and the chosen scale. The interface is always drawn at full resolution.
## Nothing here runs headless, under a tool's --script, or in automated boots, so no picture or measurement of ours moves.

const NODE_NAME := "GraphicsMeter"
const SETTLE_S := 8.0
const SAMPLE_S := 3.0
const ADAPT_EVERY_S := 0.5
const ADAPT_FLOOR := 0.5
const ADAPT_STEP := 0.05

signal measured(result: Dictionary)

var prefs: ClientPrefsStore = null
var slot := 0
var _wait := SETTLE_S
var _gpu := PackedFloat32Array()
var _cpu := PackedFloat32Array()
var _t := 0.0
var _measuring := false
var _moved := 0
var _adapt_t := 0.0
var _adapt_sum := 0.0
var _adapt_n := 0


static func mount(host: Node, p_prefs: ClientPrefsStore, p_slot: int) -> GraphicsMeter:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s") \
			or Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--bench-ride=")):
		return null
	var have := host.get_node_or_null(NODE_NAME)
	if have is GraphicsMeter:
		return have as GraphicsMeter
	var m := GraphicsMeter.new()
	m.name = NODE_NAME
	m.prefs = p_prefs
	m.slot = p_slot
	host.add_child(m)
	return m


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_measuring = _is_auto() and not GraphicsAuto.load_result().has("gpu_ms")


## Measures again from the start (Settings' "Detect Again").
func start() -> void:
	_measuring = true
	_moved = 0
	_restart(1.5)


func _is_auto() -> bool:
	return prefs != null and prefs.has_pref("graphics.quality") and String(prefs.get_pref(slot, "graphics.quality")) == "auto"


func _restart(wait_s: float) -> void:
	_wait = wait_s
	_t = 0.0
	_gpu.clear()
	_cpu.clear()


func _process(dt: float) -> void:
	var vr := get_viewport().get_viewport_rid()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vr)
	if _measuring:
		if not _is_auto():
			_measuring = false
		elif _wait > 0.0:
			_wait -= minf(dt, 0.1)
		else:
			_gpu.append(gpu)
			_cpu.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			_t += dt
			if _t >= SAMPLE_S and _gpu.size() >= 60:
				_judge()
		return
	_adapt(dt, gpu)


static func p90(a: PackedFloat32Array) -> float:
	var s := a.duplicate()
	s.sort()
	return s[mini(s.size() - 1, int(s.size() * 0.9))] if not s.is_empty() else 0.0


func _judge() -> void:
	var r := GraphicsAuto.rules()
	var res := GraphicsAuto.detect()
	var g := p90(_gpu)
	var c := p90(_cpu)
	var v := GraphicsAuto.verdict(int(res["rung"]), g, c, _moved, r)
	var step := int(v["rung"]) - int(res["rung"])
	res["rung"] = int(v["rung"])
	res["why"] = String(v["why"])
	_moved += step
	if bool(v["done"]):
		res["gpu_ms"] = snappedf(g, 0.1)
		res["cpu_ms"] = snappedf(c, 0.1)
		_measuring = false
	GraphicsAuto.store_result(res)
	if step != 0:
		GraphicsQuality.apply_prefs(prefs, slot, get_parent(), get_viewport())
	_restart(1.5)
	if bool(v["done"]):
		print("GraphicsMeter: %s" % GraphicsAuto.result_words(res, r))
		measured.emit(res)


func _adapt(dt: float, gpu: float) -> void:
	var vp := get_viewport()
	var top := GraphicsQuality.current_scale
	if not GraphicsQuality.adaptive_on:
		return
	_adapt_t += dt
	_adapt_sum += gpu
	_adapt_n += 1
	if _adapt_t < ADAPT_EVERY_S:
		return
	vp.scaling_3d_scale = adapted(vp.scaling_3d_scale, top, _adapt_sum / float(_adapt_n), 1000.0 / float(GraphicsAuto.rules()["frame_target_hz"]))
	_adapt_t = 0.0
	_adapt_sum = 0.0
	_adapt_n = 0


## The next scale: a step down above 92 % of the frame's budget, a step up below 70 %, never past `top` or ADAPT_FLOOR.
static func adapted(now: float, top: float, gpu_ms: float, budget_ms: float) -> float:
	if gpu_ms > budget_ms * 0.92:
		return maxf(snappedf(now - ADAPT_STEP, 0.01), minf(ADAPT_FLOOR, top))
	if gpu_ms < budget_ms * 0.7:
		return minf(snappedf(now + ADAPT_STEP, 0.01), top)
	return minf(now, top)
