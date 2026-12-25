extends SceneTree
## World knobs reach the inn (BACKLOG M2 follow-up): non-default magic.fire_spread_rate, sim.fire_response (none and
## basic against organised), magic.will_regen and time.day_length_min are set as world overrides on the inn scene and
## each is shown to take effect in the running world (not just in a table):
##   K1 magic.fire_spread_rate  resolved once with the store's knobs and applied BEFORE the region is built: wood's
##                              ignition in the live MatterSim follows it (2.0 -> lower than the default world's)
##   K2 sim.fire_response       a fire at the strongroom door: organised raises the alarm and the bold fetch water;
##                              basic: no alarm (only residents within 10 m act); none: nobody fetches or throws
##   K3 magic.will_regen        a drained caster's will comes back 3x as fast at 3.0
##   K4 time.day_length_min     the game clock runs 3x as fast at 10 (30 is the default)
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_knobs.gd   (exit code = fails)

const SCENE := "res://scenes/inn/inn_evening.tscn"
var fails := 0
var checks := 0


func _initialize() -> void:
	_go.call_deferred()


func ok(c: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not c:
		fails += 1
	print("  [%s] %s %s" % ["PASS" if c else "FAIL", what, str(detail)])


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _world(overrides: Dictionary) -> Dictionary:
	var sc: Node = load(SCENE).instantiate()
	sc.set("auto_local_player", false)
	sc.set("knob_overrides", overrides)
	root.add_child(sc)
	await process_frame
	var b = sc.get("bubble")
	var out := {}
	var reg: MatterRegistry = sc.get("registry")
	var region: MatterRegion = sc.get("region")
	out.spread = float(sc.get("fire_spread_applied"))
	out.store_spread = float(b.store.knob("magic.fire_spread_rate", -1.0))
	out.wood_ignite_registry = float(reg.rows["wood"].ignite)
	out.wood_ignite_sim = float(region.sim.get_material(region.ids["wood"]).get("ignite", -1.0))
	var p: Dictionary = b.join_player(0, "Knob", "a grey cloak", sc.get("_mat_voxel"), sc.get("_mat_glow"))
	await frames(5)
	var a: RigActor = p.actor
	# K3: will regen over 2 s from 10
	var w: Dictionary = b.magic.will_of(a.actor_id)
	w.cur = 10.0
	w.last_cast = -1e9
	await frames(120)
	out.will_gain = float(w.cur) - 10.0
	# K4: the game clock over 10 s of physics
	var t0: int = b.store.tick
	await frames(600)
	out.ticks_10s = b.store.tick - t0
	out.min_real_s = float(b.game_min_real_s)
	# K2: a fire at the strongroom door (an attributed heat op, as a kindle would leave), then watch the room
	var alarms := [0]
	b.fire.alarm_raised.connect(func(_id: int, _f: Dictionary) -> void: alarms[0] += 1)
	var sd: Dictionary = sc.get("strong_door")
	var lo: Vector3i = sd.cells_lo
	var hi: Vector3i = sd.cells_hi
	var mid := Vector3((lo.x + hi.x) * 0.5, lo.y + 4, (lo.z + hi.z) * 0.5) - Vector3(sc.get("REGION_LO"))
	var slot: int = region.begin_act(a.actor_id, &"kindle")
	region.add_heat(slot, region.cell_to_world(mid), 4.0, 600.0)
	var acting := {}
	for k in 50:
		await frames(30)
		for id in b.fire.intents:
			var kind := String(b.fire.intents[id].kind)
			if kind != "idle":
				acting[kind] = int(acting.get(kind, 0)) + 1
	out.mode = String(b.fire.mode)
	out.fires = b.watch.fires.size()
	out.alarms = alarms[0]
	out.acting = acting
	out.throws = int(b.fire.throws)
	sc.queue_free()
	await process_frame
	await process_frame
	return out


func _go() -> void:
	AudioServer.set_bus_mute(0, true)
	var fast := {"sim.fire_response_delay_s": 2.0}
	var base := await _world(fast)
	var o := fast.duplicate()
	o.merge({"magic.fire_spread_rate": 2.0, "sim.fire_response": "none", "magic.will_regen": 3.0, "time.day_length_min": 10.0})
	var over := await _world(o)
	var ob := fast.duplicate()
	ob["sim.fire_response"] = "basic"
	var basic := await _world(ob)
	print("  default %s\n  override %s\n  basic %s" % [base, over, basic])
	ok(is_equal_approx(over.spread, 2.0) and is_equal_approx(over.store_spread, 2.0) and is_equal_approx(base.spread, 1.0),
		"K1 magic.fire_spread_rate is the world's resolved value, the same one the store holds", "%s / store %s" % [over.spread, over.store_spread])
	ok(float(over.wood_ignite_sim) < float(base.wood_ignite_sim) - 1.0 and is_equal_approx(over.wood_ignite_sim, over.wood_ignite_registry),
		"K1 wood catches lower in the live MatterSim at 2.0", "%.0f C vs %.0f C" % [over.wood_ignite_sim, base.wood_ignite_sim])
	ok(int(base.fires) > 0 and int(base.alarms) > 0 and (int(base.acting.get("fetch", 0)) + int(base.acting.get("throw", 0))) > 0,
		"K2 organised (default): the fire is seen, the alarm raised, the bold fetch water", "alarms %d acting %s" % [base.alarms, base.acting])
	ok(String(over.mode) == "none" and int(over.fires) > 0 and int(over.acting.get("fetch", 0)) + int(over.acting.get("throw", 0)) == 0 and int(over.throws) == 0,
		"K2 none: the same fire, nobody fetches or throws", "acting %s throws %d" % [over.acting, over.throws])
	ok(String(basic.mode) == "basic" and int(basic.fires) > 0 and int(basic.alarms) == 0,
		"K2 basic: the same fire, no alarm raised (only those within 10 m act)", "alarms %d acting %s" % [basic.alarms, basic.acting])
	ok(float(over.will_gain) > float(base.will_gain) * 2.5 and float(base.will_gain) > 0.0,
		"K3 magic.will_regen 3.0: will comes back 3x as fast", "%.2f vs %.2f in 2 s" % [over.will_gain, base.will_gain])
	ok(int(over.ticks_10s) > int(base.ticks_10s) * 2 and is_equal_approx(float(over.min_real_s), 10.0 * 60.0 / 1440.0),
		"K4 time.day_length_min 10: the game clock runs 3x as fast", "%d vs %d ticks in 10 s" % [over.ticks_10s, base.ticks_10s])
	print("KNOB TEST %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)
