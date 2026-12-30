extends "res://tests/qa/pt10/pu_saves.gd"
## Lane SP, grader C, 30 December: what C's drivers share (fighting, magic, shots, riding, water). Not a test by itself.
## Keys and mouse go in as real events (pt_lib.gd), New Journey by its buttons. HARNESS, each time said in the log: weapons
## given, set down near a foe, health filled again, ten in the morning.

const ModalCard := preload("res://ui/kit/modal_card.gd")
var hits: Array = []            # every combat_hit since the last clear
var fed := false                # HARNESS: the hero's health and breath are kept while a verb is measured


func say(row: String, t: String) -> void:
	print("[C] %s | %s | %s" % [row, p.clock_str(), t])


func begin(tag: String, seed_ := 1) -> bool:
	ModalCard.force = true
	p = PT.new(self, tag)
	if not await p.boot_clicks("sandbox", seed_):
		return false
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(2.0)
	await p.close_all()
	w = p.v.world
	p.v.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append(h))
	physics_frame.connect(func() -> void:
		if fed and is_instance_valid(p.v.player_actor) and not p.v.player_actor.is_down():
			p.v.player_actor.vitals.hp = p.v.player_actor.vitals.max_hp)
	return true


func fin() -> void:
	print("[C] script errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	print("[C] DONE")
	quit(0)


func ticks(n: int) -> void:
	for _i in n:
		await physics_frame


func me() -> RigActor:
	return p.v.player_actor


func f_(id: String) -> Dictionary:
	return p.v.combat_encounters._targets_by_id.get(id, {})


## HARNESS: a weapon given and put in the hand.
func arm(base: String, opt := {}) -> ItemModel:
	var g := p.v.valley_gear.gear
	var it: ItemModel = null
	for x: ItemModel in g.ledger.list_items(0):
		if x.base_id == base and not g.ledger.is_away(0, x.item_id):
			it = x
	if it == null:
		it = GearMaker.make(g.ledger.data, base, GearMaker.context(p.v.session, 0, "middling", 700 + hits.size()), opt)
		g.take_new(it, false)
	g.equip(it.item_id)
	await p.idle(1.2)
	return it


## HARNESS: a foe made whole again, calm and where he was; the others of the camp out of the way.
func whole(f: Dictionary) -> void:
	f["hp"] = f["max_hp"]
	f["poise"] = f["max_poise"]


func alone(id: String) -> void:
	for t: Dictionary in p.v.combat_encounters._fighters:
		if String(t["kind"]) == "bandit" and String(t["id"]) != id:
			t["present"] = false
			t["alive"] = false
			(t["node"] as Node3D).visible = false


func aim(at: Vector3) -> void:
	p.look_at(at)
	var pc := p.v.player_ctrl
	for _k in 3:
		var ray := p.v._player_aim_ray()
		var to := at - (ray["origin"] as Vector3)
		var f: Vector3 = ray["forward"]
		pc.cam_pitch += atan2(to.y, Vector2(to.x, to.z).length()) - asin(clampf(f.normalized().y, -1.0, 1.0))
		pc.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
		await ticks(2)


func press(button: int, hold: int) -> void:
	p.mouse(button, true)
	await ticks(hold)
	p.mouse(button, false)


func tap(kc: int, hold := 5) -> void:
	p.raw_key(kc, true)
	await ticks(hold)
	p.raw_key(kc, false)


func view(want: StringName) -> void:
	for _i in 3:
		if p.v.player_ctrl.view == want:
			return
		await p.key("V", 5)
		await p.idle(0.8)


func rested() -> void:
	for _i in 240:
		if me().fsm.state == ActionFSM.State.IDLE:
			break
		await physics_frame
	me().vitals.stamina = me().vitals.max_stamina


## Walks to within `m` of `f` by W, looking at him.
func near(f: Dictionary, m := 1.6) -> void:
	for _i in 200:
		var at: Vector3 = f["pos"]
		p.look_at(at)
		if me().global_position.distance_to(at) <= m:
			break
		Input.action_press(&"move_forward")
		await physics_frame
	Input.action_release(&"move_forward")
	p.look_at(f["pos"])
	await ticks(2)


func st_(s: int) -> String:
	return String(ActionFSM.State.keys()[s])


func on_screen() -> Array:
	var r: Array = []
	for c: Node in root.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		var t := ""
		if c is Label or c is Button:
			t = String(c.get("text"))
		elif c is RichTextLabel:
			t = (c as RichTextLabel).get_parsed_text()
		t = t.strip_edges().replace("\n", " ")
		if t.length() > 1 and not r.has(t):
			r.append(t)
	return r
