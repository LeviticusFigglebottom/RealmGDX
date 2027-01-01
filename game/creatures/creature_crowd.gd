class_name CreatureCrowd
extends MultiMeshInstance3D
## Many animals of one species in one draw call, each in its own pose and coat, moving smoothly: the species' clips
## are in a texture and the vertex shader poses every animal from its own clip and phase. Per frame: begin(), one
## add() for each animal, finish(). A `Play` keeps one animal's clip, phase and crossfade between frames.


class Play extends RefCounted:
	var clip := 0
	var phase := 0.0
	var last := 0
	var last_phase := 0.0
	var fade := 0.0                  # 1 just changed .. 0 settled in `clip`
	var fade_s := 0.2
	var over := 0.0                  # seconds since a clip that is played once came to its end
	var begun := false               # it has been drawn before: what it does now follows on something
	var blood := 0.0                 # 0 clean .. 1: how bloody its hide is (Blood)


var model: CreatureModel = null
var motion_clips: Dictionary = {}     # name -> {i, stride, cycle_s, loop}
var _n := 0
var _box := AABB()
var _reach := 1.0                      # metres an animal may fill round its own spot, lunges included


static func make(node_name: String, species: String, outfits: Array, cap: int, shadows := false) -> CreatureCrowd:
	var c := CreatureCrowd.new()
	c.name = node_name
	c.model = CreatureLibrary.get_model(species, outfits)
	var cd: Dictionary = CreatureLibrary.spec_of(species, outfits).get("clips", {}) as Dictionary
	var k := float(CreatureLibrary.spec_of(species, outfits).get("size", 1.0))
	for n: Variant in cd:
		var d := cd[n] as Dictionary
		c.motion_clips[String(n)] = {"i": c.model.clip_index(String(n)), "stride": float(d.get("stride", 0.0)) * k, "cycle_s": float(d.get("cycle_s", 1.0)), "loop": not bool(d.get("once", false))}
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = c.model.crowd_mesh_if_free()       # null while a worker lays it: they are drawn from the frame it is there (finish)
	mm.instance_count = cap
	mm.visible_instance_count = 0
	c.multimesh = mm
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c._reach = c.model.bounds.size.length() * 0.75 + 0.5
	c.visible = false
	return c


func has_clip(n: String) -> bool:
	return motion_clips.has(n)


## Moves one animal's animation on: into `clip` (crossfading from what it did), by `dt` seconds for a timed clip or
## `metres` for a stepping one.
func advance(p: Play, clip: String, dt: float, metres := 0.0, fade_s := 0.2) -> void:
	var c: Dictionary = motion_clips.get(clip, {})
	if c.is_empty():
		return
	p.begun = true
	if int(c["i"]) != p.clip:
		p.last = p.clip
		p.last_phase = p.phase
		p.clip = int(c["i"])
		p.fade = 1.0 if fade_s > 0.0 else 0.0
		p.fade_s = maxf(fade_s, 0.001)
		if not bool(c["loop"]):
			p.phase = 0.0
		p.over = 0.0
	p.fade = maxf(0.0, p.fade - dt / p.fade_s)
	if float(c["stride"]) > 0.0:
		p.phase = fposmod(p.phase + metres / float(c["stride"]), 1.0)
	else:
		if p.phase >= 1.0 and not bool(c["loop"]):
			p.over = minf(p.over + dt, 60.0)
		p.phase += dt / maxf(0.01, float(c["cycle_s"]))
		p.phase = fposmod(p.phase, 1.0) if bool(c["loop"]) else minf(p.phase, 1.0)


## A heavy beast goes down on its knees and gets up again (clips `kneel` and `rise`), it does not melt from standing into
## lying: the clip to play now for the one that is wanted. One first seen while it lies, lies.
func by_knees(p: Play, want: String) -> String:
	if not p.begun or not has_clip("kneel") or not has_clip("rise"):
		return want
	var at := ""
	for n: String in ["kneel", "rise", "rest", "sleep"]:
		if has_clip(n) and int(motion_clips[n]["i"]) == p.clip:
			at = n
	if (at == "kneel" or at == "rise") and p.phase < 1.0:
		return at
	var low := at == "rest" or at == "sleep" or at == "kneel"
	if want == "rest" or want == "sleep":
		return want if low else "kneel"
	return "rise" if low else want


func begin() -> void:
	_n = 0


## What the shader is told of one body: phase, the phase it comes from (or 2 + the seconds since its fall ended), fade (and
## in its whole twos the fifth bits of both clips, then eight steps of blood), clip.
static func row(p: Play, coat: int) -> Color:
	return Color(p.phase, 2.0 + p.over if p.over > 0.0 and p.fade <= 0.0 else p.last_phase, smoothstep(0.0, 1.0, p.fade) + 2.0 * float(p.clip >> 4) + 4.0 * float(p.last >> 4) + 8.0 * roundf(clampf(p.blood, 0.0, 1.0) * 7.0), float((p.clip & 15) + 16 * (p.last & 15) + 256 * coat))


func add(xf: Transform3D, p: Play, coat := 0, tint := Color.WHITE) -> bool:
	if _n >= multimesh.instance_count:
		return false
	multimesh.set_instance_transform(_n, xf)
	_box = AABB(xf.origin, Vector3.ZERO) if _n == 0 else _box.expand(xf.origin)
	multimesh.set_instance_color(_n, tint)
	multimesh.set_instance_custom_data(_n, row(p, coat))
	_n += 1
	return true


func finish() -> int:
	if _n > 0 and multimesh.mesh == null:
		multimesh.mesh = model.crowd_mesh_if_free()
	multimesh.visible_instance_count = _n
	if _n > 0:
		custom_aabb = _box.grow(_reach)       # tight, so a herd out of sight costs no draw, nor one in every shadow cascade
	visible = _n > 0
	return _n
