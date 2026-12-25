class_name ValleyUplandPlace
extends Node3D
## Lane N (docs/cloud/n/reach/second_plot.md): the foot of the pines in Halungard itself, for a traveller who came by the
## signpost with his ctx (ValleyUpland.pack). A stake, a block and the stack stand on open ground a short walk from the road
## in; E there opens the card (ValleyUpland.rows / act) on Halungard's own interaction card. The hand is one of the scene's
## residents: in his hours he stands at the stack, held there as a talk holds him, and E on him opens his page of the card.
## What is done here changes only the ctx; HamletDemo.upland_out gives it to RealmLauncher as he leaves.
## Per player slot; no singletons; the week's three who want work are drawn by RealmRng.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "ValleyUplandPlace"
const SPEC_KIND := "upland"
const HOLD := "upland"

var demo: Node3D = null
var ctx: Dictionary = {}
var at := Vector3.INF
var last_line := ""
var last_result: Dictionary = {}
var card_choices: Array = []
var _sub := ""
var _card: InteractionCardPresenter = null
var _npc: HamletNpcActor = null


static func mount(p_demo: Node3D, p_ctx: Dictionary) -> ValleyUplandPlace:
	var _qt := ValleyLife.QB()
	var _qr: ValleyUplandPlace = mount_q63(p_demo, p_ctx)
	ValleyLife.QE("valley_upland_place.mount", _qt)
	return _qr


static func mount_q63(p_demo: Node3D, p_ctx: Dictionary) -> ValleyUplandPlace:
	if p_ctx.is_empty():
		return null
	var n := ValleyUplandPlace.new()
	n.name = NODE_NAME
	n.demo = p_demo
	n.ctx = p_ctx
	p_demo.add_child(n)
	n._arrive()
	return n


static func cfg() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cfg_q63()
	ValleyLife.QE("valley_upland_place.cfg", _qt)
	return _qr


static func cfg_q63() -> Dictionary:
	return ValleyUpland.data().get("place", {}) as Dictionary


func _arrive() -> void:
	var _qt := ValleyLife.QB()
	_arrive_q63()
	ValleyLife.QE("valley_upland_place._arrive", _qt)


func _arrive_q63() -> void:
	at = _find_spot()
	if not at.is_finite():
		push_warning("ValleyUplandPlace: no open ground near the road in")
		return
	ctx["been"] = true
	ctx["reeve"] = _reeve()
	ctx["folk"] = _folk()
	ctx["seekers"] = _seekers()
	ValleyUpland.visit(ctx)
	if DisplayServer.get_name() != "headless":
		_draw()
	_bring_hand()


# ------------------------------------------------------------------ the people

func _store() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _store_q63()
	ValleyLife.QE("valley_upland_place._store", _qt)
	return _qr


func _store_q63() -> Object:
	return HamletTalk.of(demo)._store()


## A resident as ValleyUpland.new_hand wants him: his key in the scene, his name and traits as his own talk has them.
func _who(r: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _who_q63(r)
	ValleyLife.QE("valley_upland_place._who", _qt)
	return _qr


func _who_q63(r: Dictionary) -> Dictionary:
	var st := _store()
	var id := int(st.call(&"person_by_key", StringName(String(r["resident_id"]))))
	if id == 0:
		return {}
	var p: Dictionary = st.call(&"person", id)
	return {"key": String(r["resident_id"]), "name": String(st.call(&"display_name", id)), "first": String(st.call(&"first_name", id)), "sex": String(r["sex"]), "age_band": String(r["age_band"]),
		"traits": Array(p.get("traits", [0, 0, 0, 0, 0, 0, 0, 0])).map(func(x: Variant) -> int: return int(x))}


func _grown(notable: bool) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _grown_q63(notable)
	ValleyLife.QE("valley_upland_place._grown", _qt)
	return _qr


func _grown_q63(notable: bool) -> Array:
	return ((demo.get(&"residents_info") as Dictionary).get("residents", []) as Array).filter(func(r: Dictionary) -> bool:
		return bool(r["is_notable"]) == notable and String(r["age_band"]) in ["adult", "youth", "elder"])


## Who lets the village's land: its first notable, else the oldest house's head.
func _reeve() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _reeve_q63()
	ValleyLife.QE("valley_upland_place._reeve", _qt)
	return _qr


func _reeve_q63() -> String:
	if String((ctx["rec"] as Dictionary)["reeve"]) != "":
		return String(ctx["rec"]["reeve"])
	for r: Dictionary in _grown(true) + _grown(false):
		var w := _who(r)
		if not w.is_empty():
			return String(w["name"])
	return ScreenWords.w("valley.upland.the_reeve")


## Four heads of houses who may want something of him, by name.
func _folk() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _folk_q63()
	ValleyLife.QE("valley_upland_place._folk", _qt)
	return _qr


func _folk_q63() -> Array:
	if not ((ctx["rec"] as Dictionary)["folk"] as Array).is_empty():
		return ctx["rec"]["folk"]
	var out: Array = []
	for r: Dictionary in _grown(false):
		var w := _who(r) if String(r["kin_label"]) == "spouse" else {}
		if not w.is_empty() and out.size() < 4 and String(w["name"]) != String(ctx["reeve"]):
			out.append(String(w["name"]))
	return out


## This week's three who want work: grown, no elder, of three houses and three given names, none who left him lately.
func _seekers() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _seekers_q63()
	ValleyLife.QE("valley_upland_place._seekers", _qt)
	return _qr


func _seekers_q63() -> Array:
	var gone: Dictionary = (ctx["rec"] as Dictionary)["gone"]
	var rows: Array = []
	for r: Dictionary in _grown(false):
		var k := String(r["resident_id"])
		if String(r["age_band"]) == "elder" or String(r["kin_label"]) == "spouse" or gone.has(k):
			continue
		rows.append([RealmRng.draw_int_range(int(demo.get(&"hamlet_seed")), AiData.key_id(k), ValleyLand.STREAM, int(ctx["day"]) / 7, 11, 0, 1 << 20), k, r])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = []
	var houses := {}
	for x: Array in rows:
		var hh := int((x[2] as Dictionary)["household_id"])
		var w2 := _who(x[2]) if not houses.has(hh) and out.size() < 3 else {}
		if not w2.is_empty() and String(w2["name"]) != String(ctx["reeve"]) and not out.any(func(o: Dictionary) -> bool: return String(o["first"]) == String(w2["first"])):
			houses[hh] = true
			out.append(w2)
	return out


## The hand stands at the stack while the day lasts (`hours`), the rest of it he lives as he always did.
func _bring_hand() -> void:
	var _qt := ValleyLife.QB()
	_bring_hand_q63()
	ValleyLife.QE("valley_upland_place._bring_hand", _qt)


func _bring_hand_q63() -> void:
	var h: Dictionary = (ctx["rec"] as Dictionary)["hand"]
	var hrs: Array = cfg().get("hours", [7, 18])
	var hr := hour()
	var want := String(h.get("key", "")) if not h.is_empty() and int(h["hurt"]) == 0 and int(h["kept"]) == 0 and hr >= float(hrs[0]) and hr < float(hrs[1]) else ""
	if _npc != null and is_instance_valid(_npc) and String(_npc.resident.get("resident_id", "")) == want:
		return
	if _npc != null and is_instance_valid(_npc):
		_npc.external_hold.erase(HOLD)
	_npc = null
	if want == "" or not at.is_finite():
		return
	for a: HamletNpcActor in demo.get(&"npc_actors"):
		if String(a.resident.get("resident_id", "")) != want:
			continue
		_npc = a
		a.external_hold[HOLD] = true
		HamletTalk.CastersT.wake(a)
		var p := at + Vector3(1.0, 0.0, 0.9)
		a.command(&"sit", {pose = &""})
		a.command(&"move", {dir = Vector3.ZERO, sprint = false})
		a.global_position = Vector3(p.x, float(demo.get(&"world").call(&"ground_y", p)) + 0.01, p.z)
		a.velocity = Vector3.ZERO
		return


func hour() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = hour_q63()
	ValleyLife.QE("valley_upland_place.hour", _qt)
	return _qr


func hour_q63() -> float:
	var rig: Variant = demo.get(&"atmosphere_rig")
	return (rig as AtmosphereRig).get_hour() if rig is AtmosphereRig and is_instance_valid(rig) else 12.0


# ------------------------------------------------------------------ the place

## Open level ground near the road in, with a clear way to it from where a traveller comes in.
func _find_spot() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _find_spot_q63()
	ValleyLife.QE("valley_upland_place._find_spot", _qt)
	return _qr


func _find_spot_q63() -> Vector3:
	var w: HamletWorld = demo.get(&"world")
	var an: Dictionary = (demo.get(&"hamlet") as Dictionary)["anchors"]
	var sp := w.world_pos(Vector3(an["spawn_road"] as Vector3i))
	var gc := w.world_pos(Vector3(an["green_centre"] as Vector3i))
	var away := atan2(sp.x - gc.x, sp.z - gc.z)
	var r := float(cfg().get("near_m", 9.0))
	while r <= float(cfg().get("far_m", 34.0)):
		for k in 24:
			var ang := away + float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0) * TAU / 24.0
			var p := sp + Vector3(sin(ang), 0.0, cos(ang)) * r
			p.y = w.ground_y(p)
			if _open(w, p, float(cfg().get("clear_m", 1.7))) and _way(w, sp, p) and _free(p):
				return p
		r += 1.5
	return Vector3.INF


func _open(w: HamletWorld, p: Vector3, half: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _open_q63(w, p, half)
	ValleyLife.QE("valley_upland_place._open", _qt)
	return _qr


func _open_q63(w: HamletWorld, p: Vector3, half: float) -> bool:
	if not is_finite(p.y):
		return false
	for ix in range(-2, 3):
		for iz in range(-2, 3):
			var q := p + Vector3(ix, 0.0, iz) * half * 0.5
			q.y = w.ground_y(q)
			if not is_finite(q.y) or absf(q.y - p.y) > 0.4 or not w.spot_ok(q):
				return false
	return true


func _way(w: HamletWorld, from: Vector3, to: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _way_q63(w, from, to)
	ValleyLife.QE("valley_upland_place._way", _qt)
	return _qr


func _way_q63(w: HamletWorld, from: Vector3, to: Vector3) -> bool:
	var n := ceili(from.distance_to(to) / 0.3)
	var side := (to - from).cross(Vector3.UP).normalized() * 0.35
	var y := w.ground_y(from)
	for i in range(1, n + 1):
		var c := from.lerp(to, float(i) / n)
		for o: Vector3 in [Vector3.ZERO, side, -side]:
			var q := c + o
			q.y = w.ground_y(q)
			if not is_finite(q.y) or not w.spot_ok(q):
				return false
		var y1 := w.ground_y(c)
		if absf(y1 - y) > 0.3:
			return false
		y = y1
	return true


## Clear of the forge, the board, the stall and the fair.
func _free(p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _free_q63(p)
	ValleyLife.QE("valley_upland_place._free", _qt)
	return _qr


func _free_q63(p: Vector3) -> bool:
	var w: HamletWorld = demo.get(&"world")
	for z: Dictionary in demo.call(&"keep_out_zones"):
		var c: Vector2 = z["centre"]
		var q := w.world_pos(Vector3(c.x, 0.0, c.y))
		if Vector2(q.x - p.x, q.z - p.z).length() < float(z["r"]) * HamletWorld.S + 2.5:
			return false
	return true


func _draw() -> void:
	var _qt := ValleyLife.QB()
	_draw_q63()
	ValleyLife.QE("valley_upland_place._draw", _qt)


func _draw_q63() -> void:
	var parts: Array = []
	for r: Array in cfg().get("props", []):
		parts.append({"model": String(r[0]), "xf": Transform3D(Basis(Vector3.UP, float(int(r[3])) * PI * 0.5), Vector3(float(r[1]), 0.0, float(r[2])))})
	var me := AiVoxelModels.merged(parts)
	if me != null:
		var mi := MeshInstance3D.new()
		mi.name = "UplandThings"
		mi.mesh = me
		add_child(mi)
		mi.global_position = at
	# The stack: a log for every two measures on it, four to a row.
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.26, 0.17)
	wood.roughness = 0.95
	var logs := mini(12, (ValleyUpland.count((ctx["rec"] as Dictionary)["stack"]) + 1) / 2)
	for i in logs:
		var m := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.14
		cyl.bottom_radius = 0.16
		cyl.height = 2.2
		cyl.radial_segments = 6
		cyl.material = wood
		m.mesh = cyl
		add_child(m)
		m.global_transform = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), at + Vector3(0.0, 0.16 + 0.27 * float(i / 4), -1.5 + 0.31 * float(i % 4) + 0.12 * float((i / 4) % 2)))


# ------------------------------------------------------------------ the key and the card

## What E can do here, as InteractPick candidates (HamletDemo.interact_candidates).
func candidates() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = candidates_q63()
	ValleyLife.QE("valley_upland_place.candidates", _qt)
	return _qr


func candidates_q63() -> Array:
	if not at.is_finite():
		return []
	var out: Array = [{"id": "upland:place", "kind": SPEC_KIND, "ref": "", "short_label": ValleyUpland.word("label"), "words": words(), "pos": at, "reach": float(cfg().get("reach_m", 2.8)), "fixed": true}]
	if _npc != null and is_instance_valid(_npc):
		out.append({"id": "upland:hand", "kind": SPEC_KIND, "ref": "hand", "words": ValleyUpland.word("talk", ValleyUpland.args_of(ctx["rec"])), "pos": _npc.global_position, "reach": 2.2, "fixed": false})
	return out


## The resident who is his hand answers as his hand, not as a passer-by.
func is_hand(key: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_hand_q63(key)
	ValleyLife.QE("valley_upland_place.is_hand", _qt)
	return _qr


func is_hand_q63(key: String) -> bool:
	return _npc != null and is_instance_valid(_npc) and String(_npc.resident.get("resident_id", "")) == key


func words() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = words_q63()
	ValleyLife.QE("valley_upland_place.words", _qt)
	return _qr


func words_q63() -> String:
	return ValleyUpland.word("label")


func open(ref: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = open_q63(ref)
	ValleyLife.QE("valley_upland_place.open", _qt)
	return _qr


func open_q63(ref: String) -> bool:
	if not at.is_finite():
		return false
	_sub = ref
	if _card == null:
		_card = InteractionCardPresenter.new()
		_card.name = "UplandCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
	_card.bind(demo.get(&"world_hud"), int(demo.get(&"local_slot")))
	_present("")
	return true


func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q63()
	ValleyLife.QE("valley_upland_place.card_open", _qt)
	return _qr


func card_open_q63() -> bool:
	return _card != null and _card.is_open()


func _present(notice: String) -> void:
	var _qt := ValleyLife.QB()
	_present_q63(notice)
	ValleyLife.QE("valley_upland_place._present", _qt)


func _present_q63(notice: String) -> void:
	var c := ValleyUpland.rows(ctx, _sub)
	card_choices = (c["choices"] as Array) + [{"id": "leave", "text": ScreenWords.w("valley.land.leave"), "enabled": true, "hint": ""}]
	_card.present({"title": String(c["title"]), "subtitle": RealmTravelSignpost.HAMLET_PLACE_NAME, "body": String(c["body"]), "facts": c["facts"], "choices": card_choices,
		"notice": {"title": String(c["title"]), "text": notice} if notice != "" else {}, "show_hints": true, "realm_material": "forge_iron"})


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q63(id)
	ValleyLife.QE("valley_upland_place._on_choice", _qt)


func _on_choice_q63(id: String) -> void:
	if id == "leave" or id == "":
		_card.dismiss()
		return
	last_result = ValleyUpland.act(ctx, id)
	last_line = String(last_result.get("line", ""))
	_sub = String(last_result.get("sub", _sub))
	if bool(last_result.get("ok", false)):
		_bring_hand()
	_present(last_line)


## What he takes home with him, and leaves here.
func out() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = out_q63()
	ValleyLife.QE("valley_upland_place.out", _qt)
	return _qr


func out_q63() -> Dictionary:
	return ctx if at.is_finite() else {}
