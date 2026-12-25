extends SceneTree
## QA, row 7: fighting from the saddle, as a player comes to it: at Harrow's Stable he buys a war saddle, whistles, mounts,
## rides at the crag's outlaws and strikes with the left button; then a spear in hand and a gallop. And a net and a flask
## thrown at a foe on foot. HARNESS: the horse, 500 coppers, the arms in his pack, being set down 40 m from the crag.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func hits_of() -> Array:
	var hits: Array = []
	p.v.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append("%s %s %.0f" % [h.get("source", "?"), h.get("target_id", "?"), float(h.get("damage", 0))]))
	return hits


func give(base: String) -> void:
	var g: ValleyGear = p.v.valley_gear
	var it := GearMaker.make(g.gear.ledger.data, base, GearMaker.context(p.v.session, 0, "middling", 701))
	if it == null:
		print("[saddle] no such thing: %s" % base)
		return
	g.gear.take_new(it, false)
	g.gear.equip(it.item_id)
	await p.idle(1.0)


func charge(label: String, passes: int) -> void:
	var a := p.v.player_actor
	var hits := hits_of()
	var hp0 := a.hp
	for k in passes:
		var f := p.nearest_foe(90.0)
		if f.is_empty():
			break
		var n0 := p.toasts.size()
		await p.walk_keys(f["pos"], 3.0, 9.0, true)          # shift held: the gallop
		var near := a.global_position.distance_to(p.v.combat_encounters.get_target_status(String(f["id"])).get("pos", f["pos"]))
		p.look_at(f["pos"])
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await p.idle(0.35)
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await p.idle(0.9)
		var on: Vector3 = f["pos"]
		await p.walk_keys(on + (on - a.global_position).normalized() * 22.0, 3.0, 5.0, true)
		var sd := ValleySaddle.find(p.v)
		print("[saddle]    %.1f m from him when he struck; strikes %d, charges %d, last %s" % [near, sd.strikes, sd.charges, str(sd.last_strike).left(260)])
		print("[saddle] %s pass %d at %s: hits so far %s, mounted %s, hp %.0f, told %s" % [label, k + 1, f["name"], str(hits), str(ValleyMounts.of(p.v).is_mounted(0)), a.hp, str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])
		if not ValleyMounts.of(p.v).is_mounted(0):
			break
	print("[saddle] %s: %d hits, hp %.0f -> %.0f, foes left near %s" % [label, hits.size(), hp0, a.hp, str(p.nearest_foe(90.0).get("name", "none"))])


func _run() -> void:
	p = PT.new(self, "saddle")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	p.v.session.surfaces.credit_coin(0, 500)
	p.v.session.purse.reconcile(0)
	await p.go(m.stable_anchor(), 1.5)
	await p.key("E")
	await p.idle(0.8)
	print("[saddle] the stable: %s %s" % [p.card_text(), str(p.card_ids())])
	await p.press_card("gear")
	await p.idle(0.8)
	print("[saddle] tack and gear: %s %s" % [p.card_text(), str(p.card_ids())])
	await p.press_card("buy:war_saddle")
	await p.idle(0.8)
	print("[saddle] bought: %s, purse %d" % [p.card_text(), p.purse()])
	await p.close_all()
	m.saddle_horse(0)
	var crag: Vector3 = p.v.world.watchtower_pos
	for arm: String in ["", "wpn.polearm.spear"]:
		if arm != "":
			await give(arm)
		var w := p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == "wolf")      # wolves stand on open ground; the crag's top is no place for a horse
		var by: Vector3 = w[0]["pos"] if not w.is_empty() else Vector3(crag.x, 0, crag.z)
		await p.teleport(Vector3(by.x + 18.0, 0, by.z - 4.0))
		m.body(0).place(p.v.player_actor.global_position + Vector3(1.5, 0, 0), 0.0)
		await p.idle(1.5)
		await p.key("E")
		await p.idle(2.0)
		print("[saddle] mounted %s, in hand '%s'" % [str(m.is_mounted(0)), p.v._active_archetype()])
		if not m.is_mounted(0):
			continue
		await charge("sword" if arm == "" else "spear", 5)
		if m.is_mounted(0):
			m.dismount(0, true)
			await p.idle(1.0)
		p.v.player_actor.heal_full() if p.v.player_actor.has_method(&"heal_full") else null
	for th: String in ["wpn.thrown.net", "wpn.thrown.flask"]:
		await give(th)
		await p.teleport(Vector3(crag.x + 8.0, 0, crag.z - 8.0))
		var f2 := p.nearest_foe(60.0)
		if f2.is_empty():
			f2 = {"name": "nobody", "pos": p.v.player_actor.global_position + Vector3(0, 0, 9)}
		p.look_at(f2["pos"])
		var hits2 := hits_of()
		var n1 := p.toasts.size()
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await p.idle(0.8)
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await p.idle(3.0)
		print("[saddle]    from %.1f m, still in his pack: %d" % [p.v.player_actor.global_position.distance_to(f2["pos"]), p.v.valley_gear.ledger().list_items(0).filter(func(i: ItemModel) -> bool: return String(i.base_id) == th).size()])
		print("[saddle] %s thrown at %s, in hand '%s': hits %s, told %s, he is now %s" % [th, f2["name"], p.v._active_archetype(), str(hits2), str(p.toasts.slice(n1).map(func(x: Dictionary) -> String: return String(x.text))), str(p.v.combat_encounters.get_target_status(String(f2.get("id", ""))) if f2.has("id") else {}).left(300)])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(500)])
	quit(0)
