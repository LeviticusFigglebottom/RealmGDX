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
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd of:39")
	if n is ValleyMusterField:
		return n as ValleyMusterField
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd of:41")
	var v := ValleyMusterField.new()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd of:42")
	v.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd of:43")
	v.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd of:44")
	p_host.add_child(v)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd of:45")
	return v


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return WarBandData.doc().get("muster_field", {}) as Dictionary


static func words(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


func _session() -> Object:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _session:58")
	return s as Object if s != null and is_instance_valid(s) else null


func local_slot() -> int:
	var zzt := Time.get_ticks_usec()
	var v: Variant = host.get(&"local_slot") if host != null else 0
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd local_slot:63")
	return int(v) if v != null else 0


func _vb() -> ValleyBattle:
	var zzt := Time.get_ticks_usec()
	return ValleyBattle.of(host) if host != null else null


func _wb() -> ValleyWarBand:
	var zzt := Time.get_ticks_usec()
	return ValleyWarBand.of(host) if host != null else null


func _ground(x: float, z: float, fallback: float) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _ground:76")
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _ground:78")
	return fallback


## The field's banner: the flattest open spot on a ring around the town's middle (off water, off the landmarks),
## found once per walked town.
func field_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	if _field_pos != Vector3.INF:
		return _field_pos
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:86")
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:87")
	var marks: Array = []
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:88")
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"get_landmarks"):
		for v: Variant in ((w as Object).call(&"get_landmarks") as Dictionary).values():
			if v is Vector3:
				marks.append(v)
			elif v is Dictionary and (v as Dictionary).get("pos") is Vector3:
				marks.append((v as Dictionary)["pos"])
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:94")
	var best := TOWN_ANCHOR + Vector3(0.0, 0.0, 60.0)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:95")
	var best_s := INF
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:96")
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
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:118")
	best.y = _ground(best.x, best.z, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:119")
	_field_pos = best
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:120")
	_field_yaw = atan2(TOWN_ANCHOR.x - best.x, TOWN_ANCHOR.z - best.z)      # the banner faces the town
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd field_pos:121")
	return _field_pos


## The valley realm's host in the field now: {id, troops, realm_name, leader} or {}.
func realm_host() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _host_row


func _refresh_host() -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:131")
	_host_row = {}
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:132")
	if s == null or s.get(&"chronicle") == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:134")
	var vb := _vb()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:135")
	var rb := vb.realm_battle()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:136")
	var sid := rb.slot_settlement(local_slot())
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:137")
	var owner := 0
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:138")
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary)["id"]) == sid:
			owner = int((st_v as Dictionary).get("owner", 0))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:141")
	var realm: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:142")
	for r_v: Variant in s.chronicle.call(&"get_realms"):
		if int((r_v as Dictionary)["id"]) == owner:
			realm = r_v
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:145")
	var aid := int(realm.get("army", 0))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:146")
	var row: Dictionary = rb.armies().get(aid, {})
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:147")
	if row.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _refresh_host:149")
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
	var zzt := Time.get_ticks_usec()
	var wb := _wb()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _keep_march:192")
	var b := wb.band() if wb != null else null
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _keep_march:193")
	var vb := _vb()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _keep_march:194")
	if b == null or vb == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _keep_march:196")
	var slot := local_slot()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _keep_march:197")
	var kept := int(b.state(slot).get("march_army", 0))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _keep_march:198")
	var live := int(vb.marching.get(slot, 0))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _keep_march:199")
	if live != 0 and live != kept:
		b.ensure_slot(slot)["march_army"] = live
	elif live == 0 and kept != 0:
		if vb.realm_battle().armies().has(kept):
			vb.march_with(slot, kept)
		else:
			b.ensure_slot(slot)["march_army"] = 0


func marching_army(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var vb := _vb()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd marching_army:210")
	return int(vb.marching.get(slot, 0)) if vb != null else 0


func _sync_props() -> void:
	var zzt := Time.get_ticks_usec()
	var out := not _host_row.is_empty()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _sync_props:215")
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
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _sync_props:233")
	var aid := marching_army(local_slot())
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _sync_props:234")
	var want := aid != 0 and out and int(_host_row.id) == aid and not _vb().is_active()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _sync_props:235")
	if want and (levy_line == null or _line_army != aid):
		_build_line(aid)
	elif not want and levy_line != null:
		_clear_line()


func line_size(troops: int) -> int:
	var zzt := Time.get_ticks_usec()
	var d := doc()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd line_size:243")
	return clampi(troops / maxi(1, int(d.get("troops_per_body", 60))), int(d.get("bodies_min", 4)), int(d.get("bodies_max", 12)))


func _build_line(aid: int) -> void:
	var zzt := Time.get_ticks_usec()
	_clear_line()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:248")
	_line_army = aid
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:249")
	levy_line = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:250")
	levy_line.name = "LevyLine"
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:251")
	add_child(levy_line)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:252")
	var at := field_pos()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:253")
	var d := doc()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:254")
	var n := line_size(int(_host_row.get("troops", 0)))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:255")
	var fwd := Vector3(sin(_field_yaw), 0.0, cos(_field_yaw))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:256")
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:257")
	var names: Array = []
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:258")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:259")
	var rw: RealmWatch = s.get(&"realm_watch") as RealmWatch if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:260")
	if rw != null and rw.levies.has(aid):
		names = ((rw.levies[aid] as Dictionary).get("names", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:262")
	var file := float(d.get("file_m", 1.6))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:263")
	for k in n:
		var p := at - fwd * float(d.get("line_back_m", 4.0)) + side * ((float(k) - float(n - 1) * 0.5) * file)
		p.y = _ground(p.x, p.z, at.y)
		var heavy := (k % 4) == 3
		var a := ValleySiegeProps.figure(levy_line, ScreenWords.w("valley.muster_field.levy", {"k": "%02d" % [k]}), aid * 131 + k * 17 + 5, "watch", "great_dane_axe" if heavy else "falchion",
			"iron", "" if heavy else "buckler", p, _field_yaw)
		levy_bodies.append(a)
		levy_names.append(String(names[k]) if k < names.size() else "")
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _build_line:271")
	_say(words("gather") % String(_host_row.get("realm_name", "")))


func _clear_line() -> void:
	var zzt := Time.get_ticks_usec()
	if levy_line != null:
		levy_line.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _clear_line:277")
	levy_line = null
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _clear_line:278")
	levy_bodies.clear()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _clear_line:279")
	levy_names.clear()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _clear_line:280")
	_line_army = 0


# ------------------------------------------------------------------ the card at the banner

func _leader() -> Node3D:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.get(&"player_actor") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _leader:287")
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


func near_banner() -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _leader()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd near_banner:292")
	if a == null or field == null or _host_row.is_empty() or bool(host.get(&"_in_dungeon")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd near_banner:294")
	var p := field_pos()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd near_banner:295")
	var d := Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd near_banner:296")
	return d <= float(doc().get("reach_m", 2.6)) and not ValleyKeyGate.yields(host, d, "soldiers")   # cloud Z: one press, one owner


func _card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _sync_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	var txt := ("[@interact] %s" % words("prompt")) if near_banner() and not _card_open() else ""
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _sync_prompt:305")
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _sync_prompt:306")
	last_prompt = txt


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _unhandled_input:312")
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _unhandled_input:314")
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _unhandled_input:316")
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and near_banner():
		open_card(local_slot())
		get_viewport().set_input_as_handled()


func choices(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choices:323")
	var wb := _wb()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choices:324")
	var mc: Dictionary = wb.march_choice(slot) if wb != null else {}
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choices:325")
	if not mc.is_empty():
		out.append(mc)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choices:327")
	out.append({"id": "leave", "text": words("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choices:328")
	return out


func open_card(slot: int, notice: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd open_card:333")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "MusterFieldCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd open_card:339")
	_card.bind(host.get(&"hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd open_card:340")
	var marching := marching_army(slot) != 0
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd open_card:341")
	var body := words("body_marching") if marching else words("body") % RealmWatch._num(int(_host_row.get("troops", 0)))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd open_card:342")
	_card.present({"title": words("title"), "subtitle": words("subtitle") % [String(_host_row.get("realm_name", "")), String(_host_row.get("leader", ""))],
		"body": body, "facts": [{"k": ScreenWords.w("valley.muster_field.host"), "v": RealmWatch._num(int(_host_row.get("troops", 0)))}, {"k": ScreenWords.w("valley.muster_field.levy_in_line"), "v": str(levy_bodies.size())}],
		"notice": notice, "choices": choices(slot), "show_hints": true, "realm_material": "forge_iron"})
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd open_card:345")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func choose(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ok := false
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choose:351")
	for c: Dictionary in choices(slot):
		if String(c.id) == id:
			ok = bool(c.get("enabled", true))
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choose:354")
	if not ok or not id.begins_with("march:"):
		return {"ok": false, "error": "not offered"}
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choose:356")
	var r := _wb().choose(slot, id)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choose:357")
	_keep_march()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choose:358")
	_sync_props()
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd choose:359")
	return r


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _on_card_choice:366")
	var r := choose(_card_slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _on_card_choice:367")
	open_card(_card_slot, {"title": words("title"), "text": String(r.get("line", ""))})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _say(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "" or host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _say:378")
	caption_log.append(text)
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _say:379")
	var cs: Variant = host.get(&"caption_strip")
	zzt = LoadTrace.zz(zzt, "valley_muster_field.gd _say:380")
	if cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", &"muster", text, SoundBank.BUS_VOICE, "", false)
