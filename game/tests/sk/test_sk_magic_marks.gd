extends SceneTree
## Cloud SK magic, marks on the body (docs/cloud/sk/reach/magic_marks.md): from New Journey (the hybrid: a sword and a
## staff), spells cast by the keys, and then what the body that is drawn really says: the uniform on its skins and on the
## first-person arms, the faces of its hands, the scars in its sculpting plan. The sculptor is turned on (headless runs
## leave it off); no pixel is looked at.
## Seeded, said here: a casting licence; the deed counters are put one short of a step (a mark takes days of play), always through
## BodyMarks.count on days before this one, and one more is then done by the player; the hero is healed, and struck or downed by hand
## in MK7 and MK8; he is set in the mill pond in MK10; the leather gloves are put into his pack in MK5.
##   MK0   New Journey: a clean body, both hands bare, the drawn mesh says where its hands' skin lies
##   MK1   three fires by the cast key: three deeds, nothing on the body, no toast is made for it
##   MK2   the fortieth fire, by the key: soot on every skin of the hero and on no other body (planted: over the day's measure it does not come)
##   MK3   in first person the arms show the same, on bare skin; back in third the body does
##   MK4   quick save, quick load: a new body, the same marks (planted: a save without the counters brings a clean one)
##   MK5   gloves on: no bare face on his hands, nobody sees soot; off again: soot
##   MK6   the setting off: clean at once in both views; on again: the marks
##   MK7   a heavy blow: a scar in the new body's plan and on no villager's; the soot is still there, the arms are new
##   MK8   he falls and wakes: the same marks
##   MK9   down in the barrow: the marks are there, and a frost cast there counts; up again: still there
##   MK10  the mill pond: the soot goes, the scar stays
##   MK9b  a foe there struck down by the hero's melee hit counts for his arm, one shot does not (the blow is placed: DungeonBestiary's own hit)
##   MK13  a written fire by the cast key counts once; the shrine card's vigil (its own call) counts as six
##   MK11  rot on his hand: a resident's greeting can speak of it and charm is harder; a glove hides it; a light on him: the devout listen
##   MK12  another person (a second journey): his own marks, none
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_marks.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const KR := preload("res://tests/sk/test_sk_marks_rules.gd")

var checks := 0
var fails := 0
var v: LivingValley
var slot := 0
var keep := true


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	FigureModel.enabled = true
	KR.plant()
	process_frame.connect(func() -> void:
		if keep and is_instance_valid(v) and is_instance_valid(v.player_actor) and v.player_actor.vitals != null:
			v.player_actor.vitals.hp = v.player_actor.vitals.max_hp)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep = false
	FigureModel.settle()
	await LJ.finish(self, j)
	print("sk_magic_marks: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 15 else 0)


# ------------------------------------------------------------------ what the drawn body says

static func _on(mi: MeshInstance3D) -> Vector4:
	var p: Variant = mi.get_instance_shader_parameter(&"body_marks")
	return p if p is Vector4 else Vector4.ZERO


## The marks on every skin of a rig; NAN when its skins do not agree or it has none.
static func skin(rig: VoxelRig) -> Vector4:
	var out := Vector4(NAN, 0, 0, 0)
	for sk in rig.skins:
		if is_nan(out.x):
			out = _on(sk)
		elif out != _on(sk):
			return Vector4(NAN, 0, 0, 0)
	return out


## The marks on the first-person arms' meshes, and how many of them show bare skin.
func arms() -> Dictionary:
	var vm := v.player_ctrl.vm
	var out := {"marks": Vector4(NAN, 0, 0, 0), "bare": 0, "n": 0}
	if vm == null or not is_instance_valid(vm):
		return out
	for arm: Node3D in [vm.arm_r, vm.arm_l]:
		for n: Node in arm.get_children() + arm.get_node("Fore").get_children():
			var mi := n as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			out["n"] += 1
			out["bare"] += 1 if bare_faces(mi.mesh) > 0 else 0
			var m := _on(mi)
			out["marks"] = m if is_nan((out["marks"] as Vector4).x) or out["marks"] == m else Vector4(NAN, 1, 0, 0)
	return out


## Corners of a mesh that say they are bare hand.
static func bare_faces(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		for uv: Vector2 in (m.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV] as PackedVector2Array):
			n += 1 if uv.x > 0.01 and uv.x < 0.5 else 0
	return n


func hands() -> int:
	var n := 0
	for sk in v.player_actor.rig.skins:
		n += bare_faces(sk.mesh)
	return n


func hero() -> Vector4:
	return skin(v.player_actor.rig)


## Other people's rigs drawn just now, and how many of them carry any mark.
func others() -> Vector2i:
	var out := Vector2i.ZERO
	for n: Node in get_nodes_in_group(VoxelRig.GROUP):
		var r := n as VoxelRig
		if r != null and r != v.player_actor.rig and not r.skins.is_empty():
			out.x += 1
			out.y += 1 if skin(r) != Vector4.ZERO else 0
	return out


# ------------------------------------------------------------------ what is seeded

func law() -> M9CasterLawMorph:
	return v.session.m9_world.caster_law_morph


## Puts a mark `short` deeds before step `step`, as days before this one would have.
func seeded(mark: String, step: int, short := 0) -> void:
	var r := BodyMarks.rule(mark)
	var l := law()
	var now := BodyMarks._tick_now(v)
	var want := int((r["steps"] as Array)[step - 1]) - short
	var row := BodyMarks._row(l, slot, mark, now)
	var have := BodyMarks.amount(l, slot, mark)
	if want > have:
		l.record_deed(slot, String(r["deed"]), want - have)
	else:
		row["off"] = int(row["off"]) + have - want
	row["t"] = now
	row["day"] = -1
	row["n"] = 0


func deeds(kind: String) -> int:
	return int(law().get_deeds(slot).get(kind, 0))


func settle(n := 60) -> void:
	await J.frames(self, n)
	var end := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < end and (v.player_actor.rig._job != null or v.valley_gear._want_look.size() > 0 or v.player_ctrl.vm == null or int(arms()["n"]) < 3):
		await process_frame
	await J.frames(self, 4)


func fire() -> bool:
	J.fill(v)
	return bool((await J.cast(self, v)).get("ok", false))


func view(which: StringName) -> void:
	if v.player_ctrl.view != which:
		await J.press(self, &"toggle_view")
		await J.frames(self, 20)


# ------------------------------------------------------------------

func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_marks")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MK0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	slot = v.local_slot
	# A licence: without one the third fire on the square brings the watch, and the arrest card, which rightly holds the view key and the
	# cast key, stood open in MK3 or not, as the watchman happened to walk.
	ValleyMagicLife.craft(v)._st(slot)["licence_until"] = 1 << 40
	await settle()
	var wore := []
	for s: String in ["hands:mid", "hands:over"]:
		if v.valley_gear.gear.worn(s) != null:
			wore.append(s)
			v.valley_gear.gear.unequip(s)
	await settle()
	var rig := v.player_actor.rig
	_gate("MK0", hero() == Vector4.ZERO and rig.figure != null and hands() > 100 and not rig.desc.has("body_marks") and int(arms()["bare"]) >= 2,
		"a clean body with bare hands", "marks %s, %d corners of bare hand, arms %s, took off %s" % [hero(), hands(), arms(), wore])
	await _soot()
	await _saved()
	await _gloves()
	await _setting()
	await _scar()
	await _fall()
	await _barrow()
	await _pond()
	await _written()
	await _people()
	await _end(j)


func _soot() -> void:
	await J.staff(self, v)
	await J.ready(self, v, "Flame")
	var was := deeds("fire_spells_cast")
	for _i in 3:
		await fire()
	await settle(40)
	_gate("MK1", deeds("fire_spells_cast") == was + 3 and hero() == Vector4.ZERO and v.player_actor.rig.skins.size() > 0, "three fires count and leave nothing to see",
		"deeds %d -> %d, %s" % [was, deeds("fire_spells_cast"), hero()])

	seeded("soot", 1, 1)
	var row := BodyMarks._row(law(), slot, "soot", BodyMarks._tick_now(v))
	row["day"] = BodyMarks._tick_now(v) / BodyMarks.TICKS_PER_DAY
	row["n"] = int(BodyMarks.rule("soot")["per_day"])
	await fire()
	await settle(40)
	var planted := hero()
	seeded("soot", 1, 1)
	var before := hero()
	var cast := await fire()
	await settle(40)
	var want := float(BodyMarks.rule("soot")["strength"][0])
	var o := others()
	_gate("MK2", planted == Vector4.ZERO and before == Vector4.ZERO and cast and is_equal_approx(hero().x, want) and hero().y == 0.0 and o.x > 0 and o.y == 0,
		"the fortieth fire soots his hands and nobody else's", "%s, planted %s, others %d with %d marked" % [hero(), planted, o.x, o.y])

	await view(&"fp")
	await settle(20)
	var a := arms()
	await view(&"tp")
	_gate("MK3", v.player_ctrl.view == &"tp" and is_equal_approx((a["marks"] as Vector4).x, want) and int(a["bare"]) >= 2 and is_equal_approx(hero().x, want), "the arms of his own view show the same", "%s, then view %s, himself %s; law %s, a card open %s" % [a, v.player_ctrl.view, hero(), ValleyMagicLife.of(v).last_law.get("what"), v._is_any_modal_open()])


func _saved() -> void:
	seeded("frost", 2)
	seeded("rot", 1)
	await settle(40)
	var had := hero()
	var body := v.player_actor.get_instance_id()
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	v.session.m9_world.caster_law_morph._slots[slot]["marks"] = {}
	v.session.m9_world.caster_law_morph._slots[slot]["deeds"]["cold_spells_cast"] = 0
	var till := Time.get_ticks_msec() + 5000      # (the body is looked at by the clock, not by the frame)
	while hero() == had and Time.get_ticks_msec() < till:
		await process_frame
	var planted := hero()
	await J.press(self, &"quick_load")
	await settle(60)
	till = Time.get_ticks_msec() + 5000
	while hero() != had and Time.get_ticks_msec() < till:
		await process_frame
	await J.frames(self, 3)
	var a := arms()
	_gate("MK4", had.x > 0.0 and had.y > had.x and had.z > 0.0 and hero() == had and a["marks"] == had and v.player_actor.get_instance_id() != body and planted != had,
		"a load brings a new body with the same marks", "%s -> %s, arms %s, planted %s" % [had, hero(), a["marks"], planted])
	law()._slots[slot]["deeds"]["rot_corruptions"] = 0
	law()._slots[slot]["deeds"]["cold_spells_cast"] = 0
	law().marks_of(slot).erase("rot")
	law().marks_of(slot).erase("frost")
	await settle(40)


func _seen() -> Dictionary:
	var dl := v.session.deeds
	return DialogueContext.listener(dl.store, ValleyTalk.of(v)._player_person())


func _gloves() -> void:
	var g := v.valley_gear.gear
	v.session.deeds.join_slot(slot)
	await settle(40)
	var bare := bool(_seen()["morph.soot"])
	var it := GearMaker.make(g.ledger.data, "arm.gloves", GearMaker.context(v.session, 0, "poor", 77))
	var iid := int(g.ledger.add_item(slot, it).get("item_id", 0))
	var on := g.equip(iid)
	await settle(60)
	var n := hands()
	var a := arms()
	var seen := bool(_seen()["morph.soot"])
	g.unequip(g.slot_of(iid))
	await settle(60)
	_gate("MK5", bool(on.get("ok", false)) and bare and n == 0 and int(a["bare"]) == 0 and not seen and hands() > 100 and bool(_seen()["morph.soot"]) and hero().x > 0.0 and arms()["marks"] == hero(),
		"gloves cover the soot from the eye and from the town's talk, off they show it", "%s; gloved: %d corners bare, arms %s, seen %s; bare again %d, %s" % [on, n, a, seen, hands(), hero()])


func _setting() -> void:
	var ov: Dictionary = v.session.game_session.config_overrides
	ov["player.morphology"] = "off"
	await settle(40)
	var off := hero()
	var off_arms: Vector4 = arms()["marks"]
	var seen := bool(_seen()["morph.soot"])
	ov["player.morphology"] = "tint"
	await settle(40)
	_gate("MK6", off == Vector4.ZERO and off_arms == Vector4.ZERO and not seen and hero().x > 0.0 and arms()["marks"] == hero(), "the setting takes them off and puts them back while he stands there",
		"off %s %s, on %s" % [off, off_arms, hero()])


func _blow(share: float) -> void:
	keep = false
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	await J.frames(self, 3)
	v.player_actor.receive_hit({"push": Vector3.FORWARD, "dir": Vector3.FORWARD, "damage": v.player_actor.vitals.max_hp * share, "kind": &"fall", "dtype": "blunt", "zone": &"torso", "knock": 0.0, "heavy": false, "attacker": null, "swing": &"left"})
	await J.frames(self, 3)
	keep = share < 1.0


func _scar() -> void:
	seeded("scars", 1, 1)
	var was := v.player_actor.rig.figure
	var arm := v.player_ctrl.vm.get_instance_id()
	await _blow(0.12)
	await settle(40)
	var light := deeds("scars_taken")
	await _blow(0.6)
	await settle(80)
	var rig := v.player_actor.rig
	var face: Array = rig.figure.sculpt.spec["face"]["marks"]
	var clean := true
	for n: Node in get_nodes_in_group(VoxelRig.GROUP):
		clean = clean and (n == rig or not (n as VoxelRig).desc.has("body_marks"))
	_gate("MK7", deeds("scars_taken") == light + 1 and rig.figure != was and "scar_cheek" in face and clean and hero().x > 0.0 and v.player_ctrl.vm.get_instance_id() != arm and arms()["marks"] == hero(),
		"a heavy blow leaves a scar in his face, a light one none; the soot is still on the new hands", "deeds %d -> %d, face %s, %s, arms %s" % [light, deeds("scars_taken"), face, hero(), arms()["marks"]])


func _fall() -> void:
	var had := hero()
	var was := deeds("scars_taken")
	v.last_defeat = {}
	await _blow(3.0)
	var down := v.player_actor.is_down()
	v._downed_t = 2.6
	var end := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < end and (v.last_defeat.is_empty() or v.player_actor.is_down() or paused):
		await process_frame
	keep = true
	await settle(90)
	_gate("MK8", down and not v.player_actor.is_down() and had.x > 0.0 and hero() == had and deeds("scars_taken") == was + 1 and "scar_cheek" in (v.player_actor.rig.figure.sculpt.spec["face"]["marks"] as Array),
		"he falls and wakes with the same marks, and the fall is one wound", "%s -> %s, deeds %d -> %d" % [had, hero(), was, deeds("scars_taken")])


func _barrow() -> void:
	J.grant(v, 12, 200, ["cold"], [])
	var had := hero()
	await J.into_barrow(self, v)
	var below := v._in_dungeon
	await settle(40)
	var there := hero()
	await J.staff(self, v)
	await J.ready(self, v, "Flame")
	seeded("soot", 2, 1)
	await fire()
	await settle(40)
	var darker := hero()
	var df := v._dungeon_foes()
	var kills := deeds("heavy_kills")
	var fell := []
	for src: String in ["melee", "arrow"]:
		for o: Dictionary in (df.occupants if df != null else []):
			if bool(o.alive) and fell.size() < (1 if src == "melee" else 2):
				df._damage_occupant(o, 99999.0, "blunt", slot, Vector3.FORWARD, 0, src)
				fell.append([src, not bool(o.alive), deeds("heavy_kills") - kills])
	if v._in_dungeon:
		await J.press(self, &"interact")
		await J.frames(self, 40)
	await settle(40)
	_gate("MK9b", fell == [["melee", true, 1], ["arrow", true, 1]], "a foe struck down hand to hand counts for the arm, one shot does not", str(fell))
	_gate("MK9", below and there == had and is_equal_approx(darker.x, float(BodyMarks.rule("soot")["strength"][1])) and hero() == darker and not v._in_dungeon,
		"the marks go down into the barrow and grow there, and come up again", "below %s, %s -> %s -> %s, up %s '%s'" % [below, had, darker, hero(), not v._in_dungeon, LJ.prompt(v)])


func _pond() -> void:
	var land: Vector2 = preload("res://world/grammar/valley_site_plan.gd").MILL_LANDING
	var had := hero()
	v.world.teleport_player(v.player_actor, Vector3(land.x + 5.0, v.world.water_level - 0.9, land.y + 4.5))
	var end := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < end and hero().x > 0.0:
		await process_frame
	var wet := v.player_actor.in_water
	await settle(20)
	_gate("MK10", had.x > 0.0 and wet and hero().x == 0.0 and arms()["marks"] == hero() and BodyMarks.of(v).steps["scars"] >= 1 and "scar_cheek" in (v.player_actor.rig.figure.sculpt.spec["face"]["marks"] as Array),
		"the mill pond takes the soot off his hands and leaves the scar", "%s -> %s, in the water %s" % [had, hero(), wet])
	v.world.teleport_player(v.player_actor, LJ.ground(v, v.world.world_pos(Vector3(v.world.anchors.spawn_road))) + Vector3.UP * 0.3)
	await J.frames(self, 60)


## A written spell, and a vigil through the shrine card's own call.
func _written() -> void:
	J.grant(v, 20, 400, [], ["cone"])
	var c := ValleyMagicLife.craft(v)
	var wrote := bool(c.write(slot, "heat", "cone").get("ok", false))
	await J.staff(self, v)
	var got := await J.ready(self, v, ValleyMagicLife.spell_name({"substance": "heat", "form": "cone"}))
	var fires := deeds("fire_spells_cast")
	J.fill(v)
	var res := await J.cast(self, v)
	var light := deeds("sanctity_blessings")
	var kept := ValleyMagicLife.keep_vigil(v, ValleyMagicLife.VIGIL + "sanctity")
	_gate("MK13", wrote and got and bool(res.get("ok", false)) and String(res.get("form", "")) == "cone" and deeds("fire_spells_cast") == fires + 1 and bool(kept["ok"]) and deeds("sanctity_blessings") == light + 6,
		"a written fire counts once, a vigil as six blessings", "written %s, %s, matter %s, fires +%d, vigil +%d" % [wrote, res.get("why", ""), res.get("matter", false), deeds("fire_spells_cast") - fires, deeds("sanctity_blessings") - light])


## Twenty greetings of every resident for this player as things stand: [how many, how many speak of the hand or the light].
## (Without the hearer's memory: in play a line is not said to him twice in a day.)
func _greets(word: PackedStringArray) -> Vector2i:
	var dl := v.session.deeds
	var pid := ValleyTalk.of(v)._player_person()
	var out := Vector2i.ZERO
	for id: int in dl.store.persons:
		if dl.store.is_player(id):
			continue
		var c := DialogueContext.build(dl.store, id, pid, dl.dialogue.memory(pid), dl.dialogue.overrides_for(pid))
		c.listener["address"] = dl.dialogue._address(c, id)
		for k in 20:
			var t: String = dl.dialogue.grammar.realise("greet.open", c, dl.dialogue._seed(id, "greet", pid) + k * 7919, {"address": false, "quirk_tics": false})
			out.x += 1
			out.y += 1 if Array(word).any(func(w: String) -> bool: return t.contains(w)) else 0
	return out


## Walks up to somebody at work who will speak of the hand (the same greeting picker, asked beforehand) and presses the
## interact key: what the talk panel then says, "" when nobody did.
func _meet_one(word: PackedStringArray) -> String:
	var talk := ValleyTalk.of(v)
	var dl := v.session.deeds
	var pid := talk._player_person()
	for a: ValleyResidents.Agent in talk._residents().agents:
		var id := dl.person_by_key(a.key)
		if id == 0 or a.phase != ValleyResidents.PH_AT:
			continue
		var c := DialogueContext.build(dl.store, id, pid, dl.dialogue.memory(pid), dl.dialogue.overrides_for(pid))
		c.listener["address"] = dl.dialogue._address(c, id)
		var t: String = dl.dialogue.grammar.realise("greet.open", c, dl.dialogue._seed(id, "greet", pid), {"address": false, "quirk_tics": false})
		if not Array(word).any(func(w: String) -> bool: return t.contains(w)):
			continue
		var at := a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.5
		await LJ.walk_to(self, v, at, 0.0)
		LJ.stand(v, at, a.pos)
		await physics_frame
		await LJ.press(self, v, &"interact")
		await J.frames(self, 3)
		if not talk.is_open():
			print("INFO nobody answered at %s: '%s', cards %s, held %s" % [a.key, v.interact_prompt(), LJ.card_ids(v), v.hud_orchestrator.get_active_suppression_reasons()])
			for _i in 4:                                 # (a stall's or a bout's card: shut, or it holds the key at everybody after)
				if LJ.card_ids(v).is_empty():
					break
				await J.press(self, &"ui_cancel")
				await J.frames(self, 3)
			continue
		var said := str(talk.last_response.get("lines", []))
		talk.close()
		await J.frames(self, 3)
		print("INFO %s was to say '%s' and said %s" % [a.key, t, said.left(300)])
		if Array(word).any(func(w: String) -> bool: return said.contains(w)):
			return "%s: %s" % [dl.store.first_name(id), t]
	return ""


func _charm() -> Dictionary:
	var dl := v.session.deeds
	var pid := dl.join_slot(slot)
	var out := {"all": 0.0, "pious": 0.0}
	for id: int in dl.store.persons:
		if id == pid or dl.store.is_player(id):
			continue
		var c := DialogueContext.build(dl.store, id, pid, dl.dialogue.memory(pid), dl.dialogue.overrides_for(pid))
		c.listener["address"] = dl.dialogue._address(c, id)
		var s: float = dl.dialogue.attitude_score("charm", pid, id, c)
		out["all"] += s
		if dl.dialogue.grammar.pole_value(c, "pious") > 0:
			out["pious"] += s
	return out


func _people() -> void:
	const GREY := ["grey hand", "gone grey", "Black veins"]
	const LIGHT := ["light on you", "light has not left"]
	var words := PackedStringArray(GREY)
	var none := _greets(words)
	var plain := _charm()
	var folk := _count()
	seeded("rot", 1)
	await settle(40)
	var rot := _greets(words)
	var hard := _charm()
	var shown := bool(_seen()["morph.rot"])
	law()._slots[slot]["deeds"]["rot_corruptions"] = 0
	law().marks_of(slot).erase("rot")
	seeded("glow", 1)
	await settle(40)
	var lit := hero()
	var kind := _charm()
	var bless := _greets(PackedStringArray(LIGHT))
	# Last, for the days it may take move people's hearts as well. The fires he laid in town made him a wanted man, and that is
	# spoken of before any hand: he has answered for them here.
	SpellCraft.of(v.session).grant_licence(slot, 90)
	var lw := ValleyLaw.of(v.session)
	lw.answer_charges(slot, lw.open_charges(slot))
	law().marks_of(slot).erase("glow")
	seeded("rot", 1)
	await settle(40)
	var face_to_face := ""
	for _i in 14:                                    # who is about changes with the hour, and what each would say with the day
		face_to_face = await _meet_one(words)
		if face_to_face != "":
			break
		ValleyLawLife.pass_minutes(v, 720)
		seeded("rot", 1)                             # (the days would wear it off his hand)
		await settle(40)
	law()._slots[slot]["deeds"]["rot_corruptions"] = 0
	law().marks_of(slot).erase("rot")
	law().marks_of(slot).erase("glow")
	seeded("glow", 1)
	await settle(60)
	var people := none.x
	_gate("MK11", face_to_face != "" and shown and none.y == 0 and rot.y * 12 > rot.x and rot.y * 2 < rot.x and bless.y > 0 and is_equal_approx(float(plain["all"]) - float(hard["all"]), 20.0 * folk)
		and lit.w > 0.0 and lit.z == 0.0 and float(kind["pious"]) > float(plain["pious"]), "a rotted hand is spoken of and trusted less, a light on him moves the devout",
		"by the interact key: %s. %d greetings: %d speak of a clean hand, %d of a grey one, %d of the light; charm in all %.0f, rotted %.0f, lit %.0f" % [face_to_face, people, none.y, rot.y, bless.y, plain["all"], hard["all"], kind["all"]])

	law().register_slot(7)
	var other := 0
	for m: String in BodyMarks.ids():
		other += BodyMarks.step_of(law(), 7, m)
	law().unregister_slot(7)
	var s2 := ValleySession.new()
	var bo := s2.boot({"seed": 11, "preset": "old_empire", "adopt_person": 0})
	var fresh := 0
	for m: String in BodyMarks.ids():
		fresh += BodyMarks.amount(s2.m9_world.caster_law_morph, 0, m)
	_gate("MK12", bool(bo.get("ok", false)) and other == 0 and fresh == 0 and hero().w > 0.0, "another person, in another seat or another journey, has none of it", "%d %d" % [other, fresh])


func _count() -> int:
	var dl := v.session.deeds
	var n := 0
	for id: int in dl.store.persons:
		n += 0 if dl.store.is_player(id) else 1
	return n
