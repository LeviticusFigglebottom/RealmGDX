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
	var zzt := Time.get_ticks_usec()
	if p_ctx.is_empty():
		return null
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd mount:29")
	var n := ValleyUplandPlace.new()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd mount:30")
	n.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd mount:31")
	n.demo = p_demo
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd mount:32")
	n.ctx = p_ctx
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd mount:33")
	p_demo.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd mount:34")
	n._arrive()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd mount:35")
	return n


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyUpland.data().get("place", {}) as Dictionary


func _arrive() -> void:
	var zzt := Time.get_ticks_usec()
	at = _find_spot()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _arrive:44")
	if not at.is_finite():
		push_warning("ValleyUplandPlace: no open ground near the road in")
		return
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _arrive:47")
	ctx["been"] = true
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _arrive:48")
	ctx["reeve"] = _reeve()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _arrive:49")
	ctx["folk"] = _folk()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _arrive:50")
	ctx["seekers"] = _seekers()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _arrive:51")
	ValleyUpland.visit(ctx)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _arrive:52")
	if DisplayServer.get_name() != "headless":
		_draw()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _arrive:54")
	_bring_hand()


# ------------------------------------------------------------------ the people

func _store() -> Object:
	var zzt := Time.get_ticks_usec()
	return HamletTalk.of(demo)._store()


## A resident as ValleyUpland.new_hand wants him: his key in the scene, his name and traits as his own talk has them.
func _who(r: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _store()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _who:66")
	var id := int(st.call(&"person_by_key", StringName(String(r["resident_id"]))))
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _who:67")
	if id == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _who:69")
	var p: Dictionary = st.call(&"person", id)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _who:70")
	return {"key": String(r["resident_id"]), "name": String(st.call(&"display_name", id)), "first": String(st.call(&"first_name", id)), "sex": String(r["sex"]), "age_band": String(r["age_band"]),
		"traits": Array(p.get("traits", [0, 0, 0, 0, 0, 0, 0, 0])).map(func(x: Variant) -> int: return int(x))}


func _grown(notable: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	return ((demo.get(&"residents_info") as Dictionary).get("residents", []) as Array).filter(func(r: Dictionary) -> bool:
		return bool(r["is_notable"]) == notable and String(r["age_band"]) in ["adult", "youth", "elder"])


## Who lets the village's land: its first notable, else the oldest house's head.
func _reeve() -> String:
	var zzt := Time.get_ticks_usec()
	if String((ctx["rec"] as Dictionary)["reeve"]) != "":
		return String(ctx["rec"]["reeve"])
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _reeve:83")
	for r: Dictionary in _grown(true) + _grown(false):
		var w := _who(r)
		if not w.is_empty():
			return String(w["name"])
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _reeve:87")
	return ScreenWords.w("valley.upland.the_reeve")


## Four heads of houses who may want something of him, by name.
func _folk() -> Array:
	var zzt := Time.get_ticks_usec()
	if not ((ctx["rec"] as Dictionary)["folk"] as Array).is_empty():
		return ctx["rec"]["folk"]
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _folk:94")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _folk:95")
	for r: Dictionary in _grown(false):
		var w := _who(r) if String(r["kin_label"]) == "spouse" else {}
		if not w.is_empty() and out.size() < 4 and String(w["name"]) != String(ctx["reeve"]):
			out.append(String(w["name"]))
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _folk:99")
	return out


## This week's three who want work: grown, no elder, of three houses and three given names, none who left him lately.
func _seekers() -> Array:
	var zzt := Time.get_ticks_usec()
	var gone: Dictionary = (ctx["rec"] as Dictionary)["gone"]
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _seekers:105")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _seekers:106")
	for r: Dictionary in _grown(false):
		var k := String(r["resident_id"])
		if String(r["age_band"]) == "elder" or String(r["kin_label"]) == "spouse" or gone.has(k):
			continue
		rows.append([RealmRng.draw_int_range(int(demo.get(&"hamlet_seed")), AiData.key_id(k), ValleyLand.STREAM, int(ctx["day"]) / 7, 11, 0, 1 << 20), k, r])
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _seekers:111")
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _seekers:112")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _seekers:113")
	var houses := {}
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _seekers:114")
	for x: Array in rows:
		var hh := int((x[2] as Dictionary)["household_id"])
		var w2 := _who(x[2]) if not houses.has(hh) and out.size() < 3 else {}
		if not w2.is_empty() and String(w2["name"]) != String(ctx["reeve"]) and not out.any(func(o: Dictionary) -> bool: return String(o["first"]) == String(w2["first"])):
			houses[hh] = true
			out.append(w2)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _seekers:120")
	return out


## The hand stands at the stack while the day lasts (`hours`), the rest of it he lives as he always did.
func _bring_hand() -> void:
	var zzt := Time.get_ticks_usec()
	var h: Dictionary = (ctx["rec"] as Dictionary)["hand"]
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _bring_hand:126")
	var hrs: Array = cfg().get("hours", [7, 18])
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _bring_hand:127")
	var hr := hour()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _bring_hand:128")
	var want := String(h.get("key", "")) if not h.is_empty() and int(h["hurt"]) == 0 and int(h["kept"]) == 0 and hr >= float(hrs[0]) and hr < float(hrs[1]) else ""
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _bring_hand:129")
	if _npc != null and is_instance_valid(_npc) and String(_npc.resident.get("resident_id", "")) == want:
		return
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _bring_hand:131")
	if _npc != null and is_instance_valid(_npc):
		_npc.external_hold.erase(HOLD)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _bring_hand:133")
	_npc = null
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _bring_hand:134")
	if want == "" or not at.is_finite():
		return
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _bring_hand:136")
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
	var zzt := Time.get_ticks_usec()
	var rig: Variant = demo.get(&"atmosphere_rig")
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd hour:152")
	return (rig as AtmosphereRig).get_hour() if rig is AtmosphereRig and is_instance_valid(rig) else 12.0


# ------------------------------------------------------------------ the place

## Open level ground near the road in, with a clear way to it from where a traveller comes in.
func _find_spot() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var w: HamletWorld = demo.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _find_spot:160")
	var an: Dictionary = (demo.get(&"hamlet") as Dictionary)["anchors"]
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _find_spot:161")
	var sp := w.world_pos(Vector3(an["spawn_road"] as Vector3i))
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _find_spot:162")
	var gc := w.world_pos(Vector3(an["green_centre"] as Vector3i))
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _find_spot:163")
	var away := atan2(sp.x - gc.x, sp.z - gc.z)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _find_spot:164")
	var r := float(cfg().get("near_m", 9.0))
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _find_spot:165")
	while r <= float(cfg().get("far_m", 34.0)):
		for k in 24:
			var ang := away + float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0) * TAU / 24.0
			var p := sp + Vector3(sin(ang), 0.0, cos(ang)) * r
			p.y = w.ground_y(p)
			if _open(w, p, float(cfg().get("clear_m", 1.7))) and _way(w, sp, p) and _free(p):
				return p
		r += 1.5
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _find_spot:173")
	return Vector3.INF


func _open(w: HamletWorld, p: Vector3, half: float) -> bool:
	var zzt := Time.get_ticks_usec()
	if not is_finite(p.y):
		return false
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _open:179")
	for ix in range(-2, 3):
		for iz in range(-2, 3):
			var q := p + Vector3(ix, 0.0, iz) * half * 0.5
			q.y = w.ground_y(q)
			if not is_finite(q.y) or absf(q.y - p.y) > 0.4 or not w.spot_ok(q):
				return false
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _open:185")
	return true


func _way(w: HamletWorld, from: Vector3, to: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var n := ceili(from.distance_to(to) / 0.3)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _way:190")
	var side := (to - from).cross(Vector3.UP).normalized() * 0.35
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _way:191")
	var y := w.ground_y(from)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _way:192")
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
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _way:203")
	return true


## Clear of the forge, the board, the stall and the fair.
func _free(p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var w: HamletWorld = demo.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _free:209")
	for z: Dictionary in demo.call(&"keep_out_zones"):
		var c: Vector2 = z["centre"]
		var q := w.world_pos(Vector3(c.x, 0.0, c.y))
		if Vector2(q.x - p.x, q.z - p.z).length() < float(z["r"]) * HamletWorld.S + 2.5:
			return false
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _free:214")
	return true


func _draw() -> void:
	var zzt := Time.get_ticks_usec()
	var parts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _draw:219")
	for r: Array in cfg().get("props", []):
		parts.append({"model": String(r[0]), "xf": Transform3D(Basis(Vector3.UP, float(int(r[3])) * PI * 0.5), Vector3(float(r[1]), 0.0, float(r[2])))})
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _draw:221")
	var me := AiVoxelModels.merged(parts)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _draw:222")
	if me != null:
		var mi := MeshInstance3D.new()
		mi.name = "UplandThings"
		mi.mesh = me
		add_child(mi)
		mi.global_position = at
	# The stack: a log for every two measures on it, four to a row.
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _draw:229")
	var wood := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _draw:230")
	wood.albedo_color = Color(0.36, 0.26, 0.17)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _draw:231")
	wood.roughness = 0.95
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _draw:232")
	var logs := mini(12, (ValleyUpland.count((ctx["rec"] as Dictionary)["stack"]) + 1) / 2)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _draw:233")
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
	var zzt := Time.get_ticks_usec()
	if not at.is_finite():
		return []
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd candidates:252")
	var out: Array = [{"id": "upland:place", "kind": SPEC_KIND, "ref": "", "short_label": ValleyUpland.word("label"), "words": words(), "pos": at, "reach": float(cfg().get("reach_m", 2.8)), "fixed": true}]
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd candidates:253")
	if _npc != null and is_instance_valid(_npc):
		out.append({"id": "upland:hand", "kind": SPEC_KIND, "ref": "hand", "words": ValleyUpland.word("talk", ValleyUpland.args_of(ctx["rec"])), "pos": _npc.global_position, "reach": 2.2, "fixed": false})
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd candidates:255")
	return out


## The resident who is his hand answers as his hand, not as a passer-by.
func is_hand(key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return _npc != null and is_instance_valid(_npc) and String(_npc.resident.get("resident_id", "")) == key


func words() -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyUpland.word("label")


func open(ref: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if not at.is_finite():
		return false
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd open:270")
	_sub = ref
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd open:271")
	if _card == null:
		_card = InteractionCardPresenter.new()
		_card.name = "UplandCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd open:276")
	_card.bind(demo.get(&"world_hud"), int(demo.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd open:277")
	_present("")
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd open:278")
	return true


func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and _card.is_open()


func _present(notice: String) -> void:
	var zzt := Time.get_ticks_usec()
	var c := ValleyUpland.rows(ctx, _sub)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _present:287")
	card_choices = (c["choices"] as Array) + [{"id": "leave", "text": ScreenWords.w("valley.land.leave"), "enabled": true, "hint": ""}]
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _present:288")
	_card.present({"title": String(c["title"]), "subtitle": RealmTravelSignpost.HAMLET_PLACE_NAME, "body": String(c["body"]), "facts": c["facts"], "choices": card_choices,
		"notice": {"title": String(c["title"]), "text": notice} if notice != "" else {}, "show_hints": true, "realm_material": "forge_iron"})


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if id == "leave" or id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _on_choice:296")
	last_result = ValleyUpland.act(ctx, id)
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _on_choice:297")
	last_line = String(last_result.get("line", ""))
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _on_choice:298")
	_sub = String(last_result.get("sub", _sub))
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _on_choice:299")
	if bool(last_result.get("ok", false)):
		_bring_hand()
	zzt = LoadTrace.zz(zzt, "valley_upland_place.gd _on_choice:301")
	_present(last_line)


## What he takes home with him, and leaves here.
func out() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ctx if at.is_finite() else {}
