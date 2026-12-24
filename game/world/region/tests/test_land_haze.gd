extends SceneTree
## The haze of every land by fair day and at dusk, from the numbers the engine's own fog and sky are given (no window): a mountain
## stands darker than the sky just over it, never a pale wall; at dusk it takes the sky's colour on that side; and the farthest
## ridge still shows its form. The formulas are Godot's: scene_forward_clustered.glsl fog_process, sky.glsl, ProceduralSkyMaterial.
## godot --headless --path game --script res://world/region/tests/test_land_haze.gd   (-- table: every number)

const HOURS := [12.0, 18.0]
const RIDGES := [900.0, 1400.0, 1900.0]      # the hills behind the pages, the ring's first and its last ridge, in metres
const UP_DEG := [4.0, 10.0]                  # how high the skyline stands over the eye
const BY_DAY := 1.0                          # a ridge at most this much of the sky's lightness over it (linear) by day ...
const AT_RIM := 1.04                         # ... and at the very horizon
const AT_DUSK := 1.06
const HUE_OFF := 0.09                        # at dusk, the haze's hue off the sky's on that side (difference of rgb shares)
const STONE := 0.18                          # white chalk and snow may outshine the sky: the haze is judged on stone no lighter than this
const FORM := 0.13                           # what is left of the last ridge's own light and shade behind the haze
const OLD_MOOR := {"fog_color": "#a8b0b8", "fog_density": 0.003}

var _n := 0
var _bad := 0
var _rig: AtmosphereRig


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	_n += 1
	_bad += 0 if cond else 1
	print("%s %s" % ["ok  " if cond else "FAIL", what])


func _run() -> void:
	_rig = AtmosphereRig.new()
	root.add_child(_rig)
	await process_frame
	var lands: Dictionary = RegionBiomeLook.load_looks().get("biomes", {})
	var table := OS.get_cmdline_user_args().has("table")
	var ids := lands.keys()
	ids.sort()
	for h: float in HOURS:
		var worst := {"pale": 0.0, "hue": 0.0, "form": 1.0}
		var at := {}
		var fails: PackedStringArray = []
		for id: String in ids:
			var m := _measure(lands[id], (lands[id] as Dictionary).get("atmosphere", {}), h)
			if table:
				print("     %s %02d: %s" % [id.rpad(18), int(h), m])
			for k: String in worst:
				if (float(m[k]) < float(worst[k])) if k == "form" else (float(m[k]) > float(worst[k])):
					worst[k] = m[k]
					at[k] = id
			if not _holds(m, h):
				fails.append("%s %s" % [id, m])
		_ok(fails.is_empty(), "%02d h, %d lands: no mountain paler than the sky over it (worst %.2f of the limit, %s), the last ridge keeps %.2f of its form (%s), hue off the sky's %.3f (%s)%s"
			% [int(h), ids.size(), worst["pale"], at.get("pale"), worst["form"], at.get("form"), worst["hue"], at.get("hue"), "" if fails.is_empty() else ": " + "; ".join(fails)])
	for h2: float in HOURS:
		var old := _measure(lands["highland_moor"], OLD_MOOR.merged((lands["highland_moor"] as Dictionary)["atmosphere"]), h2)
		_ok(not _holds(old, h2), "planted: the moor's old haze fails at %02d h (%s)" % [int(h2), old])
	print("LAND HAZE: %s (%d checks)" % ["PASS" if _bad == 0 else "FAIL %d" % _bad, _n])
	_rig.free()
	quit(1 if _bad > 0 else 0)


func _holds(m: Dictionary, h: float) -> bool:
	return float(m["pale"]) <= 1.0 and float(m["form"]) >= FORM and (h < 17.0 or float(m["hue"]) <= HUE_OFF)


## pale: the worst lightness of a ridge over that of the sky just above it, as a share of what is allowed; form and hue as above.
func _measure(land: Dictionary, air: Dictionary, h: float) -> Dictionary:
	_rig.apply_snapshot({"weather_state": "clear", "season": "Summer", "hour": int(h), "minute": 0, "sky_tint": air["sky_tint"], "light_tint": air["light_tint"],
		"biome_fog_color": air["fog_color"], "biome_fog_density": air["fog_density"], "visibility_m": 160}, {"apply_shader_globals": false, "precip_density_scale": 0.0})
	var env := _rig.world_env.environment
	var sky := env.sky.sky_material as ProceduralSkyMaterial
	var sun := _rig.sun_light
	var to_sun := sun.global_basis.z.normalized()
	var beam := _v(sun.light_color.srgb_to_linear()) * sun.light_energy
	var fog := _v(env.fog_light_color.srgb_to_linear()) * env.fog_light_energy
	var stone := Vector3.ZERO
	var rock: Array = (land.get("ground", {}) as Dictionary).get("rock", ["#808080"])
	for hx: String in rock:
		stone += _v(Color(hx).srgb_to_linear()) / float(rock.size())
	stone *= minf(1.0, STONE / maxf(_light(stone), 0.0001))
	var around := _v(sky.sky_top_color.srgb_to_linear()).lerp(_v(sky.ground_horizon_color.srgb_to_linear()), 0.5) * env.ambient_light_energy
	var pale := 0.0
	var hue := 0.0
	for a in 16:
		for up: float in UP_DEG:
			var ang := TAU * float(a) / 16.0
			var flat := Vector3(sin(ang), 0.0, cos(ang))
			var see := (flat * cos(deg_to_rad(up)) + Vector3.UP * sin(deg_to_rad(up))).normalized()
			var plain := _sky(sky, see, to_sun, beam)
			var haze := fog.lerp(plain, env.fog_aerial_perspective) + beam * PI * pow(maxf(see.dot(to_sun), 0.0), 8.0) * env.fog_sun_scatter
			var over := plain.lerp(haze, env.fog_sky_affect)
			var face := (Vector3.UP - flat).normalized()           # a slope of 45 degrees that looks at the eye
			var lit := stone * (beam * maxf(face.dot(to_sun), 0.0) + around)
			for r: float in RIDGES:
				var ridge := lit.lerp(haze, 1.0 - exp(-r * env.fog_density))
				pale = maxf(pale, _light(ridge) / _light(over) / (AT_DUSK if h >= 17.0 else (AT_RIM if up < 5.0 else BY_DAY)))
				if r == RIDGES[-1]:
					var d := haze / maxf(haze.x + haze.y + haze.z, 0.0001) - over / maxf(over.x + over.y + over.z, 0.0001)
					hue = maxf(hue, maxf(absf(d.x), maxf(absf(d.y), absf(d.z))))
	return {"pale": snappedf(pale, 0.001), "form": snappedf(exp(-RIDGES[-1] * env.fog_density), 0.001), "hue": snappedf(hue, 0.001)}


## ProceduralSkyMaterial over the horizon.
func _sky(m: ProceduralSkyMaterial, see: Vector3, to_sun: Vector3, beam: Vector3) -> Vector3:
	var c := _v(m.sky_top_color.srgb_to_linear()).lerp(_v(m.sky_horizon_color.srgb_to_linear()), clampf(pow(1.0 - see.y, 0.6 / m.sky_curve), 0.0, 1.0)) * m.sky_energy_multiplier
	var near := see.dot(to_sun)
	var edge := cos(deg_to_rad(m.sun_angle_max))
	if near > edge:
		c = c.lerp(beam, clampf(pow(1.0 - (1.0 - near) / (1.0 - edge), 1.6 / pow(m.sun_curve, 1.4)), 0.0, 1.0))
	return c


func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _light(v: Vector3) -> float:
	return v.dot(Vector3(0.2126, 0.7152, 0.0722))
