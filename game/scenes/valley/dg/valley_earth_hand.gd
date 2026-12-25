class_name ValleyEarthHand
extends Node
## Lane DG (docs/cloud/dg/EARTH.md): the player's hand in the ground. `dig_tool` takes a spade or a pick from the pack
## into the hands (again: the other one; once more: away). With it in hand an attack is a stroke: the same body, the
## same wind-up, and where the blow lands the cell under the eye gives way after as many strokes as it is hard. Block
## puts a clod back, or stone or wood out of the pack.
##
## What comes out goes to the one pack, by what was dug (data/ai/earth.json yields); a dug cell takes the world's time
## as well. Digging where it is not allowed is refused in words; digging what is another's is a deed, with whoever saw.
## One per local slot, under ValleyEarth. Everything a player reads is in the data.

const TOOLS: Array[StringName] = [&"spade", &"pick"]
const LOOK := {&"spade": "woodaxe", &"pick": "war_pick"}
const MOVES := "wpn.heavy.woodaxe"       # both hands on a long haft: a chopping swing
const DEED_EVERY := 12                   # cells of another's ground to one deed

var slot := 0
var earth: ValleyEarth = null
var held := &""
var target := {}                         # {cell, normal, mat, ok}: what the eye rests on with a tool in hand
var _seen := {}                          # `target` a tick ago: the view turns with the blow already in its first tick
var damage := {}                         # Vector3i -> strokes' worth already struck
var spoil := 0                           # clods of earth carried
var part := {}                           # material name -> cells towards the next measure
var minutes := 0                         # the world's time owed
var block := EarthStrata.SET_EARTH
var strokes := 0
var last := {}                           # the last stroke's outcome (tests read it)
var last_line := ""
var _swing := -1
var _marked := -1                        # the swing `_mark` was taken for
var _mark := {}                          # what he looked at when he began it: the blow lands there, wherever the view sways to
var _bad_cells := 0
var _loadout: WeaponLoadoutController = null
var _dust: HoofDust = null
var _said := {}
var _hint := ""
var _shown := ""                        # _hint as the HUD wrote it
var _other_use := false


func _host() -> Node:
	return earth.host


func _actor() -> RigActor:
	var a: Variant = _host().get("player_actor")
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


func _ctrl() -> PlayerController:
	var c: Variant = _host().get("player_ctrl")
	return c as PlayerController if c is PlayerController and is_instance_valid(c) else null


static func row(tool_id: StringName) -> Dictionary:
	return (ValleyEarth.data().get("tools", {}) as Dictionary).get(String(tool_id), {})


## Is the tool in the pack (ItemLedger `kit.<thing>`)?
func has(tool_id: StringName) -> bool:
	var land := ValleyLand.of(_host())
	var led := land._ledger()
	if led == null or not led.is_slot_active(slot):
		return false
	var id := "kit." + String(row(tool_id).get("thing", ""))
	return led.list_items(slot).any(func(it: ItemModel) -> bool: return it.base_id == id)


## The next tool in the pack, or none. Returns what is in the hands now.
func cycle() -> StringName:
	var at := TOOLS.find(held)
	for k in range(at + 1, TOOLS.size()):
		if has(TOOLS[k]):
			hold(TOOLS[k])
			return held
	if held == &"":
		say("no_tool")
	hold(&"")
	return held


static func busy_hand(h: ValleyEarthHand) -> bool:
	return is_instance_valid(h) and h.held != &""


func hold(tool_id: StringName) -> void:
	if tool_id == held:
		return
	var had := held
	held = tool_id
	_swing = -1
	target = {}
	if held != &"":
		_loadout = WeaponLoadoutController.new(slot)
		_loadout.equip_slot(1, MOVES, "iron")
		_loadout.select_slot(1)
		say("take_out_" + String(held))
	else:
		_show_hint()
		_loadout = null
		if had != &"":
			say("put_away")
	if _host().has_method(&"_apply_active_weapon_loadout_to_player"):
		_host().call(&"_apply_active_weapon_loadout_to_player", false)


## The loadout the body moves by while a tool is in hand (LivingValley asks), or null.
func loadout() -> WeaponLoadoutController:
	return _loadout if held != &"" else null


## The thing itself, for the hand and for the first-person view.
func tool_node() -> Node3D:
	var n := WeaponMeshFactory.build_item(LOOK[held], "great_dane_axe" if held == &"spade" else "war_pick", "iron")
	if n == null or held != &"spade":
		return n
	# A spade: the woodcutter's haft and holds, an ash blade shod with iron where the bit was.
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).mesh = _spade_mesh()
		for o: Node in n.find_children("*", "MeshInstance3D", true, false):
			if o != m:
				o.queue_free()
		break
	return n


static var _spade: ArrayMesh = null      # op_lint: static ok, main thread only

static func _spade_mesh() -> ArrayMesh:
	if _spade != null:
		return _spade
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(String((ValleyEarth.data()["tones"] as Dictionary)["haft"]))
	wood.roughness = 0.9
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(String((ValleyEarth.data()["tones"] as Dictionary)["iron"]))
	iron.metallic = 0.6
	iron.roughness = 0.55
	var m := ArrayMesh.new()
	for b: Array in [
		[Vector3(0.028, 0.028, 0.98), Vector3(0, 0, 0.33), wood], [Vector3(0.028, 0.12, 0.028), Vector3(0, 0, -0.16), wood],
		[Vector3(0.022, 0.19, 0.16), Vector3(0, 0, 0.88), wood], [Vector3(0.028, 0.2, 0.17), Vector3(0, 0, 1.03), iron],
	]:
		var box := BoxMesh.new()
		box.size = b[0]
		var st := SurfaceTool.new()
		st.append_from(box, 0, Transform3D(Basis.IDENTITY, b[1]))
		st.set_material(b[2])
		st.commit(m)
	_spade = m
	return m


func _unhandled_input(e: InputEvent) -> void:
	if not _awake() or not InputMap.has_action(&"dig_tool"):
		return
	if e.is_action_pressed(&"dig_tool"):
		cycle()
		get_viewport().set_input_as_handled()


## No digging behind a page, in the saddle, in the water, on one's back or in a dungeon.
func _awake() -> bool:
	var a := _actor()
	var c := _ctrl()
	if a == null or c == null or not c.input_enabled or a.is_down() or a.dead or a.is_riding() or a.is_swimming:
		return false
	return earth.world != null and _hands_free() and not ValleyWorld.in_dungeon(a.global_position)


## His hands are not wanted elsewhere: at the oars, in the lock-up, building.
func _hands_free() -> bool:
	var by: Variant = _host().get("hands_stowed_by")
	return not (by is Dictionary) or (by as Dictionary).is_empty()


func _physics_process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if held == &"":
		return
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:181")
	if not _awake():
		if _actor() == null or not _hands_free() or _actor().is_riding() or _actor().is_swimming or ValleyWorld.in_dungeon(_actor().global_position):
			hold(&"")
		else:
			target = {}
			_show_hint()
		return
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:188")
	if not has(held):
		hold(&"")
		return
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:191")
	_look()
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:192")
	_show_hint()
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:193")
	var f := _actor().fsm
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:194")
	if f == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:196")
	if f.is_attack() and f.swing_id != _marked:
		_marked = f.swing_id
		_mark = _seen
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:199")
	_seen = target
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:200")
	if f.is_attack() and f.is_active() and f.swing_id != _swing:
		_swing = f.swing_id
		if not _mark.is_empty() and earth.solid(_mark["cell"]):
			target = _mark
		stroke(f.heavy)
	zzt = LoadTrace.zz(zzt, "valley_earth_hand.gd _physics_process:205")
	if Input.is_action_just_pressed(&"block"):
		put_back()


## The cell under the eye, within reach of the tool.
func _look() -> void:
	target = {}
	var r := _ctrl().aim_ray()
	var from: Vector3 = r["origin"]
	var fwd: Vector3 = r["forward"]
	var a := _actor()
	var eye := a.global_position + Vector3(0.0, 1.45, 0.0)
	var reach := ValleyEarth.limit("reach_m")
	var q := PhysicsRayQueryParameters3D.create(from, from + fwd * (reach + from.distance_to(eye) + 2.5), 1)
	q.exclude = [a.get_rid()]
	var space := a.get_world_3d().direct_space_state
	var hit := space.intersect_ray(q)
	# From behind his shoulder the eye often rests a step too far off: the tool bites as near to it as it can reach.
	if not hit.is_empty() and (hit["position"] as Vector3).distance_to(eye) > reach:
		var to: Vector3 = (hit["position"] as Vector3) - eye
		var flat := Vector3(to.x, 0.0, to.z).limit_length(1.5)
		q.from = eye
		q.to = eye + flat + Vector3(0.0, -reach, 0.0)
		hit = space.intersect_ray(q)
	if hit.is_empty() or (hit["position"] as Vector3).distance_to(eye) > reach or not ValleyEarth._is_ground(hit["collider"] as Node):
		return
	var at: Vector3 = hit["position"]
	var n: Vector3 = hit["normal"]
	var c := EarthLedger.cell_of(at - n * 0.03)
	if not earth.solid(c):                  # a height map's ramp lies a little over or under its cells
		for d: Vector3i in [Vector3i.DOWN, Vector3i(roundi(-n.x), 0, 0), Vector3i(0, 0, roundi(-n.z)), Vector3i(roundi(-n.x), -1, roundi(-n.z))]:
			if earth.solid(c + d):
				c += d
				break
	if not earth.solid(c):
		return
	while n.y > 0.5 and earth.solid(c + Vector3i.UP) and c.y < earth.ledger.top(c.x, c.z):
		c.y += 1
	target = {"cell": c, "at": at, "normal": n, "mat": earth.material(c)}
	earth.warm(c)


## The HUD's line while a tool is in hand: what it would bite. It gives way to whatever the interact key would do here,
## and goes with the tool: a line of ours left standing would hold the key back everywhere (action_context_interact).
func _show_hint() -> void:
	var hud := _hud()
	if hud == null:
		return
	var txt := ""
	if held != &"" and not target.is_empty() and _awake():
		if Engine.get_physics_frames() % 6 == 0 or _hint == "":
			_other_use = _host().has_method(&"key_use") and not (_host().call(&"key_use") as Dictionary).is_empty()
		if not _other_use:
			var nm: String = EarthStrata.NAMES.get(int(target["mat"]), "")
			var y: Variant = (ValleyEarth.data()["yields"] as Dictionary).get(nm)
			txt = ValleyEarth.word("prompt" if y == null else "prompt_part", {"tool": String(held).capitalize(), "ground": String((ValleyEarth.data().get("ground", {}) as Dictionary).get(nm, nm)),
				"n": int(part.get(nm, 0)), "of": int((y as Array)[1]) if y != null else 0})
	if txt == _hint:
		return
	if txt != "":
		hud.show_prompt(txt)
	elif hud.prompt_is_manual() and hud.prompt_text() == _shown:      # never another's words
		hud.clear_prompt()
	_hint = txt
	_shown = hud.prompt_text()


func _hud() -> ValleyHUD:
	var h: Variant = _host().get("hud") if _host() != null else null
	return h as ValleyHUD if h is ValleyHUD and is_instance_valid(h) else null


## One blow of the tool in hand at `target`. A heavy blow takes the cells beside it too where the ground is loose.
func stroke(heavy := false) -> Dictionary:
	last = {"ok": false}
	if target.is_empty():
		return last
	var a := _actor()
	var t := row(held)
	if a.vitals != null and (a.vitals.stamina < float(t["stamina"]) or not a.vitals.spend(float(t["stamina"]))):
		say("tired")
		return last
	var c: Vector3i = target["cell"]
	var m := earth.material(c)
	var nm: String = EarthStrata.NAMES.get(m, "")
	var loose := EarthStrata.is_loose(m)
	var power := float(t["loose"] if loose or m == EarthStrata.SET_WOOD else t["rock"])
	strokes += 1
	_feel(target["at"], m, loose)
	if power <= 0.0:
		say("too_hard")
		return last
	var may := earth.may_dig(slot, c)
	if not bool(may["ok"]):
		say(String(may["key"]), String(may["reason"]))
		last = may
		return last
	var need := float((ValleyEarth.data()["strokes"] as Dictionary).get(nm, 3.0))
	damage[c] = float(damage.get(c, 0.0)) + power * (1.6 if heavy else 1.0)
	last = {"ok": true, "broken": false, "mat": nm, "need": need, "done": damage[c]}
	if float(damage[c]) < need:
		return last
	if damage.size() > 256:
		damage.clear()
	damage.erase(c)
	var cells: Array[Vector3i] = [c]
	if heavy and loose:
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			if earth.material(c + d) == m and cells.size() < 3 and earth.solid(c + d):
				cells.append(c + d)
	var res := earth.dig(slot, cells, held)
	last = {"ok": bool(res["ok"]), "broken": true, "mat": nm, "dug": res["dug"], "goods": _take_goods(res["dug"]), "deed": res["deed"]}
	if StringName(res["deed"]) != &"":
		_deed(res, target["at"])
	if m == EarthStrata.STAINED or m == EarthStrata.PALED:
		say("stained" if m == EarthStrata.STAINED else "paled")
	return last


## What was dug goes into the pack, by whole measures; the rest waits for the next cell.
func _take_goods(dug: Dictionary) -> Dictionary:
	var got := {}
	var y: Dictionary = ValleyEarth.data()["yields"]
	var mins: Dictionary = ValleyEarth.data()["minutes"]
	for nm: String in dug:
		var n := int(dug[nm])
		var rock := y.has(nm) or nm == "set_stone"
		minutes += n * int(mins.get(nm, mins["rock" if rock else "loose"]))
		if not y.has(nm):
			if nm != "set_wood" and nm != "set_stone":
				spoil = mini(spoil + n, int(ValleyEarth.limit("spoil_max")))
			continue
		var good: String = y[nm][0]
		part[nm] = int(part.get(nm, 0)) + n
		var whole := int(part[nm]) / int(y[nm][1])
		if whole > 0:
			part[nm] = int(part[nm]) - whole * int(y[nm][1])
			got[good] = int(got.get(good, 0)) + whole
			ValleyLand.of(_host())._give(slot, StringName(good), whole)
			say(good)
	var pay := int(mins["pay_in"])
	if minutes >= pay:
		var due := minutes / pay * pay
		minutes -= due
		ValleyLand.of(_host()).pass_time(due)
	return got


## Another's ground, or the town's: a deed, once for so many cells, with whoever saw it.
func _deed(res: Dictionary, at: Vector3) -> void:
	say("deed", String(res["reason"]))
	_bad_cells += (res["cells"] as Array).size()
	if _bad_cells < DEED_EVERY and _bad_cells != (res["cells"] as Array).size():
		return
	if _bad_cells >= DEED_EVERY:
		_bad_cells = 0
	var s: ValleySession = earth._session()
	var deeds: Variant = s.get(&"deeds") if s != null else null
	if not (deeds is ValleyDeeds) or not _host().has_method(&"_deeds_presenter"):
		return
	var dp: ValleyDeedsPresenter = _host().call(&"_deeds_presenter")
	(deeds as ValleyDeeds).record(slot, &"Dig", {"pos": at, "observers": dp.observers(), "los": dp._los, "magnitude": 0.5})


## Puts a block before the face the eye rests on.
func put_back() -> Dictionary:
	if target.is_empty():
		return {"ok": false}
	var n: Vector3 = target["normal"]
	var ax := n.abs().max_axis_index()
	var d := Vector3i.ZERO
	d[ax] = 1 if n[ax] > 0.0 else -1
	var c: Vector3i = (target["cell"] as Vector3i) + d
	if not can_place(block):
		return {"ok": false}
	var res := place(c, block)
	if not bool(res["ok"]) and String(res.get("reason", "")) != "":
		say("refused", String(res["reason"]))
	return res


## Has he what one block of `use` takes: a clod, or stone or timber (one good makes several, blocks.per)?
func can_place(use: int) -> bool:
	if use == EarthStrata.SET_EARTH:
		return spoil > 0
	var good := &"stone" if use == EarthStrata.SET_STONE else &"timber"
	return int(part.get("block_" + String(good), 0)) > 0 or ValleyLand.of(_host())._goods(slot, good) > 0


## Sets one block and takes what it costs: the one way for the tool in hand and for the builder's card (ValleyWorks).
func place(c: Vector3i, use: int) -> Dictionary:
	if not can_place(use):
		return {"ok": false, "reason": ValleyEarth.word("no_block_%s" % EarthStrata.NAMES[use])}
	var res := earth.set_block(slot, c, use)
	if bool(res["ok"]):
		_spend_block(use)
		_feel(EarthLedger.centre(c), use, true)
	return res


func _spend_block(use: int) -> void:
	if use == EarthStrata.SET_EARTH:
		spoil -= 1
		return
	var good := &"stone" if use == EarthStrata.SET_STONE else &"timber"
	var k := "block_" + String(good)
	if int(part.get(k, 0)) <= 0:
		ValleyLand.of(_host())._take_good(slot, good, 1)
		part[k] = int(ValleyEarth.data()["blocks"][EarthStrata.NAMES[use]]["per"])
	part[k] = int(part[k]) - 1


## Dust, clods and the sound of it.
func _feel(at: Vector3, m: int, loose: bool) -> void:
	var a := _actor()
	if DisplayServer.get_name() != "headless":
		if _dust == null or not is_instance_valid(_dust):
			_dust = HoofDust.new()
			earth.add_child(_dust)
		var back := a.global_position - at
		back.y = 0.0
		_dust.puff(at, back.normalized() if back.length() > 0.01 else Vector3.FORWARD, &"turf" if m == EarthStrata.TURF else (&"dirt" if loose else &"stone"), 1.0)
	var br: Variant = _host().get("audio_bridge")
	if br is WorldAudioBridge:
		var cue := &"step_dirt_1" if loose else &"hoof_stone_1"
		(br as WorldAudioBridge).play_layer(cue, at, slot, 0.8 if loose else 1.25 + 0.1 * float(EarthStrata.is_ore(m)), 3.0)


func say(key: String, text := "") -> void:
	last_line = text if text != "" else ValleyEarth.word(key)
	var now := Time.get_ticks_msec()
	if last_line == "" or now - int(_said.get(last_line, -100000)) < 6000:
		return
	_said[last_line] = now
	var hud: Variant = _host().get("hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", last_line)


func capture() -> Dictionary:
	if spoil == 0 and part.is_empty() and minutes == 0:
		return {}
	var p := {}
	var ks := part.keys()
	ks.sort()
	for k: String in ks:
		p[k] = int(part[k])
	return {"schema_version": ValleyEarthSave.SCHEMA_VERSION, "spoil": spoil, "part": p, "minutes": minutes}


func apply(d: Dictionary) -> void:
	spoil = clampi(int(d.get("spoil", 0)), 0, 999)
	minutes = clampi(int(d.get("minutes", 0)), 0, 1440)
	part = {}
	for k: Variant in (d.get("part", {}) as Dictionary):
		part[String(k)] = clampi(int(d["part"][k]), 0, 999)
