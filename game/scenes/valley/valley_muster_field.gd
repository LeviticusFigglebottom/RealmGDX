class_name ValleyMusterField
extends Node3D
## The muster field (part "war", round 2): where the valley realm's host gathers before a battle. While the realm has
## a host in the field (the Chronicle's army of the valley's owner) a banner stands at a field edge off the town; the
## interact key by it opens a card offering "March with the levy" (the same choice as the training yard's muster card,
## ValleyWarBand.march_choice / choose -> ValleyBattle.march_with). When a slot marches with the host, the levy stands
## dressed in a line behind the banner (the war band's and the battle's own bodies: ValleySiegeProps.figure; named
## from RealmWatch's levy roll), and stays there until the battle opens (ValleyBattle: the same levy fights in its
## line) or the march ends; then the line is taken down.
## Bounded and regulated: data/combat/warband.json `muster_field` (line size from the host's troops, clamped).
## The march itself is kept with the war band (WarBand slot state `march_army`, saved in valley_warband) and given
## back to ValleyBattle after a load. Ticked from ValleyWarBand.frame. MULTIPLAYER_READY: per slot. Draws: none.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "ValleyMusterField"
const TOWN_ANCHOR := Vector3(6.5, 0.0, -22.5)    # the notice board (ValleyDeeds.NOTICE_BOARD_POS)

var host: Node = null
var auto_tick := true
var last_prompt := ""
var caption_log: Array = []
var field: Node3D = null
var levy_line: Node3D = null
var levy_bodies: Array = []           # EncounterActor
var levy_names: Array = []
var _field_pos := Vector3.INF
var _field_yaw := 0.0
var _line_army := 0
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _prompt_owned := false
var _acc := 0.0
var _last_tick := -1
var _host_row: Dictionary = {}       # the valley realm's host now ({} = none): {id, troops, name, leader, realm_name}


static func of(p_host: Node) -> ValleyMusterField:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyMusterField:
		return n as ValleyMusterField
	var v := ValleyMusterField.new()
	v.name = NODE_NAME
	v.host = p_host
	p_host.add_child(v)
	return v


static func doc() -> Dictionary:
	return WarBandData.doc().get("muster_field", {}) as Dictionary


static func words(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


func _session() -> Object:
	var s: Variant = host.get(&"session") if host != null else null
	return s as Object if s != null and is_instance_valid(s) else null


func local_slot() -> int:
	var v: Variant = host.get(&"local_slot") if host != null else 0
	return int(v) if v != null else 0


func _vb() -> ValleyBattle:
	return ValleyBattle.of(host) if host != null else null


func _wb() -> ValleyWarBand:
	return ValleyWarBand.of(host) if host != null else null


func _ground(x: float, z: float, fallback: float) -> float:
	var w: Variant = host.get(&"world") if host != null else null
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	return fallback


## The field's banner: the flattest open spot on a ring around the town's middle (off water, off the landmarks),
## found once per walked town.
func field_pos() -> Vector3:
	if _field_pos != Vector3.INF:
		return _field_pos
	var w: Variant = host.get(&"world") if host != null else null
	var marks: Array = []
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"get_landmarks"):
		for v: Variant in ((w as Object).call(&"get_landmarks") as Dictionary).values():
			if v is Vector3:
				marks.append(v)
			elif v is Dictionary and (v as Dictionary).get("pos") is Vector3:
				marks.append((v as Dictionary)["pos"])
	var best := TOWN_ANCHOR + Vector3(0.0, 0.0, 60.0)
	var best_s := INF
	for r_v: Variant in doc().get("dist_m", [64.0]):
		var r := float(r_v)
		for i in 16:
			var ang := float(i) / 16.0 * TAU
			var c := TOWN_ANCHOR + Vector3(sin(ang), 0.0, cos(ang)) * r
			var score := absf(r - 60.0) * 0.05
			if w != null and is_instance_valid(w):
				var o := w as Object
				if o.has_method(&"is_walkable") and not bool(o.call(&"is_walkable", Vector3(c.x, float(o.call(&"ground_y_at", c.x, c.z)), c.z))):
					continue
				if o.has_method(&"river_edge_at") and float(o.call(&"river_edge_at", c.x, c.z)) < 8.0:
					continue
				if o.has_method(&"height_range_at"):
					var hr: Vector2 = o.call(&"height_range_at", c.x, c.z, 10.0, 10.0)
					score += (hr.y - hr.x) * 2.0
			for mk: Vector3 in marks:
				var d := Vector2(mk.x - c.x, mk.z - c.z).length()
				if d < 24.0:
					score += (24.0 - d) * 0.6
			if score < best_s:
				best_s = score
				best = c
	best.y = _ground(best.x, best.z, 0.0)
	_field_pos = best
	_field_yaw = atan2(TOWN_ANCHOR.x - best.x, TOWN_ANCHOR.z - best.z)      # the banner faces the town
	return _field_pos


## The valley realm's host in the field now: {id, troops, realm_name, leader} or {}.
func realm_host() -> Dictionary:
	return _host_row


func _refresh_host() -> void:
	var s := _session()
	_host_row = {}
	if s == null or s.get(&"chronicle") == null:
		return
	var vb := _vb()
	var rb := vb.realm_battle()
	var sid := rb.slot_settlement(local_slot())
	var owner := 0
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary)["id"]) == sid:
			owner = int((st_v as Dictionary).get("owner", 0))
	var realm: Dictionary = {}
	for r_v: Variant in s.chronicle.call(&"get_realms"):
		if int((r_v as Dictionary)["id"]) == owner:
			realm = r_v
	var aid := int(realm.get("army", 0))
	var row: Dictionary = rb.armies().get(aid, {})
	if row.is_empty():
		return
	_host_row = {"id": aid, "troops": int(row.get("troops", 0)), "realm_name": String(realm.get("name", ScreenWords.w("valley.activity_stations.the_realm_2"))),
		"leader": RealmWatch._leader_name(row)}


# ------------------------------------------------------------------ every frame

func frame(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if auto_tick:
		tick(dt)


func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd tick:162")
	if s == null or s.get(&"chronicle") == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd tick:164")
	var now := int(s.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd tick:165")
	if now != _last_tick:
		_last_tick = now
		_refresh_host()
		_keep_march()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd tick:169")
	var in_dungeon := bool(host.get(&"_in_dungeon")) if host != null else false
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd tick:170")
	if field != null:
		field.visible = not in_dungeon
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd tick:172")
	if levy_line != null:
		levy_line.visible = not in_dungeon
		if not in_dungeon:
			for a_v: Variant in levy_bodies:
				var a := a_v as EncounterActor
				if a != null and is_instance_valid(a):
					a.targets = []
					a.move_speed_now = 0.0
					a.encounter_tick(dt)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd tick:181")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd tick:182")
	if _acc >= 0.2:
		_acc = 0.0
		_sync_props()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd tick:185")
	_sync_prompt()              # every frame: the words never lag the key (ValleyKeyGate.put_words)


## The march is kept with the band (saved); after a load ValleyBattle hears of it again. A march with a host that is
## no longer in the field ends.
func _keep_march() -> void:
	var wb := _wb()
	var b := wb.band() if wb != null else null
	var vb := _vb()
	if b == null or vb == null:
		return
	var slot := local_slot()
	var kept := int(b.state(slot).get("march_army", 0))
	var live := int(vb.marching.get(slot, 0))
	if live != 0 and live != kept:
		b.ensure_slot(slot)["march_army"] = live
	elif live == 0 and kept != 0:
		if vb.realm_battle().armies().has(kept):
			vb.march_with(slot, kept)
		else:
			b.ensure_slot(slot)["march_army"] = 0


func marching_army(slot: int) -> int:
	var vb := _vb()
	return int(vb.marching.get(slot, 0)) if vb != null else 0


func _sync_props() -> void:
	var out := not _host_row.is_empty()
	if out and field == null:
		field = Node3D.new()
		field.name = "MusterField"
		add_child(field)
		var at := field_pos()
		var rgb: Array = doc().get("banner_rgb", [0.2, 0.3, 0.6])
		ValleySiegeProps.camp_banner(field, at, _field_yaw, Color(float(rgb[0]), float(rgb[1]), float(rgb[2])), "MusterBanner")
		var fwd := Vector3(sin(_field_yaw), 0.0, cos(_field_yaw))
		var side := Vector3(fwd.z, 0.0, -fwd.x)
		for i in 2:
			var p := at - fwd * 12.0 + side * (float(i) * 2.0 - 1.0) * 6.0
			p.y = _ground(p.x, p.z, at.y)
			ValleySiegeProps.camp_tent(field, p, _field_yaw, ScreenWords.w("valley.sellswords.tent", {"i": int(i)}))
		CampGround.under(field, host.get(&"world"))
	elif not out and field != null:
		field.queue_free()
		field = null
	# The levy line: while the local slot marches with the host and no battle is on the field.
	var aid := marching_army(local_slot())
	var want := aid != 0 and out and int(_host_row.id) == aid and not _vb().is_active()
	if want and (levy_line == null or _line_army != aid):
		_build_line(aid)
	elif not want and levy_line != null:
		_clear_line()


func line_size(troops: int) -> int:
	var d := doc()
	return clampi(troops / maxi(1, int(d.get("troops_per_body", 60))), int(d.get("bodies_min", 4)), int(d.get("bodies_max", 12)))


func _build_line(aid: int) -> void:
	_clear_line()
	_line_army = aid
	levy_line = Node3D.new()
	levy_line.name = "LevyLine"
	add_child(levy_line)
	var at := field_pos()
	var d := doc()
	var n := line_size(int(_host_row.get("troops", 0)))
	var fwd := Vector3(sin(_field_yaw), 0.0, cos(_field_yaw))
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	var names: Array = []
	var s := _session()
	var rw: RealmWatch = s.get(&"realm_watch") as RealmWatch if s != null else null
	if rw != null and rw.levies.has(aid):
		names = ((rw.levies[aid] as Dictionary).get("names", []) as Array).duplicate()
	var file := float(d.get("file_m", 1.6))
	for k in n:
		var p := at - fwd * float(d.get("line_back_m", 4.0)) + side * ((float(k) - float(n - 1) * 0.5) * file)
		p.y = _ground(p.x, p.z, at.y)
		var heavy := (k % 4) == 3
		var a := ValleySiegeProps.figure(levy_line, ScreenWords.w("valley.muster_field.levy", {"k": "%02d" % [k]}), aid * 131 + k * 17 + 5, "watch", "great_dane_axe" if heavy else "falchion",
			"iron", "" if heavy else "buckler", p, _field_yaw)
		levy_bodies.append(a)
		levy_names.append(String(names[k]) if k < names.size() else "")
	_say(words("gather") % String(_host_row.get("realm_name", "")))


func _clear_line() -> void:
	if levy_line != null:
		levy_line.queue_free()
	levy_line = null
	levy_bodies.clear()
	levy_names.clear()
	_line_army = 0


# ------------------------------------------------------------------ the card at the banner

func _leader() -> Node3D:
	var a: Variant = host.get(&"player_actor") if host != null else null
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


func near_banner() -> bool:
	var a := _leader()
	if a == null or field == null or _host_row.is_empty() or bool(host.get(&"_in_dungeon")):
		return false
	var p := field_pos()
	var d := Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length()
	return d <= float(doc().get("reach_m", 2.6)) and not ValleyKeyGate.yields(host, d, "soldiers")   # cloud Z: one press, one owner


func _card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _sync_prompt() -> void:
	var txt := ("[@interact] %s" % words("prompt")) if near_banner() and not _card_open() else ""
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _unhandled_input(event: InputEvent) -> void:
	if host == null or not is_inside_tree():
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and near_banner():
		open_card(local_slot())
		get_viewport().set_input_as_handled()


func choices(slot: int) -> Array:
	var out: Array = []
	var wb := _wb()
	var mc: Dictionary = wb.march_choice(slot) if wb != null else {}
	if not mc.is_empty():
		out.append(mc)
	out.append({"id": "leave", "text": words("leave"), "hint": "", "enabled": true})
	return out


func open_card(slot: int, notice: Dictionary = {}) -> void:
	_card_slot = slot
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "MusterFieldCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get(&"hud_orchestrator"), slot)
	var marching := marching_army(slot) != 0
	var body := words("body_marching") if marching else words("body") % RealmWatch._num(int(_host_row.get("troops", 0)))
	_card.present({"title": words("title"), "subtitle": words("subtitle") % [String(_host_row.get("realm_name", "")), String(_host_row.get("leader", ""))],
		"body": body, "facts": [{"k": ScreenWords.w("valley.muster_field.host"), "v": RealmWatch._num(int(_host_row.get("troops", 0)))}, {"k": ScreenWords.w("valley.muster_field.levy_in_line"), "v": str(levy_bodies.size())}],
		"notice": notice, "choices": choices(slot), "show_hints": true, "realm_material": "forge_iron"})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func choose(slot: int, id: String) -> Dictionary:
	var ok := false
	for c: Dictionary in choices(slot):
		if String(c.id) == id:
			ok = bool(c.get("enabled", true))
	if not ok or not id.begins_with("march:"):
		return {"ok": false, "error": "not offered"}
	var r := _wb().choose(slot, id)
	_keep_march()
	_sync_props()
	return r


func _on_card_choice(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	var r := choose(_card_slot, choice_id)
	open_card(_card_slot, {"title": words("title"), "text": String(r.get("line", ""))})


func _on_card_dismissed() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _say(text: String) -> void:
	if text == "" or host == null:
		return
	caption_log.append(text)
	var cs: Variant = host.get(&"caption_strip")
	if cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", &"muster", text, SoundBank.BUS_VOICE, "", false)
