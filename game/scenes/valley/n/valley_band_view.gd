class_name ValleyBandView
extends Node
## Lane N review (INBOX_Z 03:00 ET, item 9 and "Seen by me in the pictures"; docs/cloud/n/reach/review_band.md). One
## node under LivingValley (`ValleyBandView.of(valley)`, built by the lane-N hook in ValleyEconomyBinding.after_world_ready)
## for the player's own slot (host.local_slot).
##   fight   `foes_engaged`: an enemy fights the player now (the valley's fighters and wolves, the wild beasts). While
##           it is true no follower offers the interact key (ValleyCompanionLife.interact_candidates asks here).
##   places  the one met: what the interact key would use (a person, a stall, a road encounter) once the hero has stood
##           still a moment, kept while its card is open. ValleyWarBand._spots asks `place_spots` and the band, which
##           follows behind and to the side, stands aside from the lines camera -> the one met and hero -> the one met.
##   panel   the band in words ("Two with you, following; in good heart.") in the HUD's own wash and hand, shown only
##           when it matters: when the words change, in a fight, and on an order key (the band's own keys); hidden
##           under a card. ValleyWarBand's numbers line (hud_text) stays for tests and its debug switch.
## Words and numbers: data/ai/valley_weave.json "band". No RNG; nothing saved (the band saves itself).

const NODE_NAME := "ValleyBandView"
const FOCUS_TICK_S := 0.1
const INK := Color("#f2e8d2")
const _Art := preload("res://ui/kit/ui_art.gd")

var host: Node = null
var focus := Vector3.INF              # the one met, on the ground (INF: nobody)
var focus_id := ""                    # the interact target's id
var focus_active := false             # the band stands aside for it now
var still_t := 0.0
var panel_text := ""                  # the words now ("" with no band)
var shown := false                    # the panel is up
var show_log: Array = []              # [{why, text}] each time the panel came up or its words changed while up
var _pick_pos := Vector3.INF
var _pick_id := ""
var _was_modal := false
var _last_hero := Vector3.INF
var _acc := 0.0
var _show_left := 0.0
var _shown_text := ""
var _shouts_seen := -1
var _layer: CanvasLayer = null
var _panel: PanelContainer = null
var _label: Label = null


static func of(p_host: Node) -> ValleyBandView:
	var n := find(p_host)
	if n != null:
		return n
	var r := ValleyBandView.new()
	r.name = NODE_NAME
	r.host = p_host
	p_host.add_child(r)
	return r


## The node if it is there (never builds one).
static func find(p_host: Node) -> ValleyBandView:
	if p_host == null or not is_instance_valid(p_host):
		return null
	var n := p_host.get_node_or_null(NODE_NAME)
	return n as ValleyBandView if n is ValleyBandView else null


static func sec() -> Dictionary:
	return ValleyWeave.sec("band")


static func place_f(key: String, fallback: float) -> float:
	return float((sec().get("place", {}) as Dictionary).get(key, fallback))


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((sec().get("words", {}) as Dictionary).get(key, key)), args)


static func count_word(n: int) -> String:
	var c: Array = sec().get("count", [])
	return String(c[n]) if n >= 0 and n < c.size() else str(n)


## An enemy fights the player of `slot` now (the valley's fighters and wolves, the wild beasts).
static func foes_engaged(lv: Node, slot: int = -1) -> bool:
	if lv == null or not is_instance_valid(lv):
		return false
	var sl := slot if slot >= 0 else int(lv.get(&"local_slot"))
	var ce: Variant = lv.get(&"combat_encounters")
	if ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat") and bool((ce as Object).call(&"is_player_in_combat", sl)):
		return true
	if lv.has_method(&"_wild_foes"):
		var wf: Variant = lv.call(&"_wild_foes")
		if wf is Object and is_instance_valid(wf) and (wf as Object).has_method(&"is_player_in_combat") and bool((wf as Object).call(&"is_player_in_combat", sl)):
			return true
	return false


func _slot() -> int:
	return int(host.get(&"local_slot")) if host != null else 0


func _hero() -> Node3D:
	var a: Variant = host.get(&"player_actor") if host != null else null
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


func _modal() -> bool:
	return host != null and host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open"))


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not is_instance_valid(host):
		return
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd _process:109")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd _process:110")
	if _acc >= FOCUS_TICK_S:
		tick_focus(_acc)
		_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd _process:113")
	tick_panel(dt)


# ------------------------------------------------------------------ the one met

## Who the hero is meeting: the interact key's pick (its point) once he has stood still_s, or while its card is open.
func tick_focus(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var hero := _hero()
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:121")
	if hero == null:
		focus_active = false
		return
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:124")
	var hp := hero.global_position
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:125")
	var sp := Vector2(hp.x - _last_hero.x, hp.z - _last_hero.z).length() / maxf(dt, 0.001) if _last_hero.is_finite() else 0.0
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:126")
	_last_hero = hp
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:127")
	still_t = still_t + dt if sp < place_f("still_speed", 0.6) else 0.0
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:128")
	var modal := _modal()
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:129")
	if not modal:
		_pick_pos = Vector3.INF
		_pick_id = ""
		if host.has_method(&"key_use"):
			var ku: Dictionary = host.call(&"key_use")
			var t: Dictionary = ku.get("pick", {}) as Dictionary
			if t.get("pos") is Vector3:
				_pick_pos = t["pos"]
				_pick_id = String(t.get("id", ""))
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:138")
	if modal and not _was_modal:
		focus = _pick_pos                          # the card just opened: the one it was opened on
		focus_id = _pick_id
	elif not modal:
		focus = _pick_pos
		focus_id = _pick_id
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:144")
	_was_modal = modal
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_focus:145")
	focus_active = focus.is_finite() and (modal or still_t >= place_f("still_s", 0.4))


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## `p` pushed off each segment of `segs` ([[Vector3 a, Vector3 b]], flat) to at least `clear` metres.
static func off_lines(p: Vector3, segs: Array, clear: float, fallback_dir: Vector3) -> Vector3:
	var q := p
	for _it in 3:
		for s: Array in segs:
			var a := _flat(s[0])
			var ab := _flat(s[1]) - a
			var pp := _flat(q)
			var t := clampf((pp - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			if t <= 0.0 or t >= 1.0:
				continue
			var c := a + ab * t
			var off := pp - c
			var d := off.length()
			if d >= clear:
				continue
			var dir := off / d if d > 0.01 else Vector2(fallback_dir.x, fallback_dir.z).normalized()
			var np := c + dir * clear
			q = Vector3(np.x, q.y, np.y)
	return q


## Where the camera looks from (the viewport's camera; behind and over the hero if there is none).
func camera_pos(lp: Vector3, toward: Vector3) -> Vector3:
	var vp := get_viewport() if is_inside_tree() else null
	var cam := vp.get_camera_3d() if vp != null else null
	if cam != null and is_instance_valid(cam):
		return cam.global_position
	return lp - toward * 4.0 + Vector3(0.0, 2.5, 0.0)


## ValleyWarBand._spots (follow): with someone met, the band's places turned to them: behind the hero and aside,
## off the lines camera -> them and hero -> them. A member who is the one met keeps where he stands. `out` is
## [[Vector3, yaw]] per living member; returns it (changed in place).
func place_spots(wb: Object, slot: int, live: Array, out: Array, lp: Vector3) -> Array:
	if not focus_active or not focus.is_finite():
		return out
	var d := Vector3(focus.x - lp.x, 0.0, focus.z - lp.z)
	if d.length() < 0.3:
		return out
	var dir := d.normalized()
	var right := Vector3(dir.z, 0.0, -dir.x)
	var cam := camera_pos(lp, dir)
	var segs: Array = [[cam, focus], [lp, focus]]
	var back := place_f("back_m", 1.4)
	var aside := place_f("aside_m", 2.6)
	var clear := place_f("clear_m", 1.4)
	var yaw := atan2(dir.x, dir.z)
	var k := 0
	var rows := {1: 0, -1: 0}
	for i in out.size():
		var bd: Dictionary = wb.call(&"body_of", slot, String((live[i] as Dictionary)["id"])) if i < live.size() else {}
		var bp: Variant = bd.get("pos")
		if bp is Vector3 and Vector2((bp as Vector3).x - focus.x, (bp as Vector3).z - focus.z).length() < 1.0:
			out[i] = [bp, yaw]                     # the one met is this member: he stays where he is
			continue
		# Each keeps to the side he is on (never across behind the hero, through the camera's line); one in the
		# middle takes the side with fewer.
		var side := 1 if k % 2 == 0 else -1
		if bp is Vector3:
			var lat := ((bp as Vector3) - lp).dot(right)
			if absf(lat) > 0.4:
				side = 1 if lat > 0.0 else -1
			elif rows[1] != rows[-1]:
				side = 1 if rows[1] < rows[-1] else -1
		var row: int = rows[side]
		rows[side] = row + 1
		var p := lp - dir * (back + float(row) * 0.9) + right * float(side) * (aside + float(row) * 1.3)
		p = off_lines(p, segs, clear, right * float(side))
		p.y = (out[i] as Array)[0].y
		out[i] = [p, yaw]
		k += 1
	return out


# ------------------------------------------------------------------ the panel

## The band in words for `slot` ("" with nobody in it).
func words_for(wb: ValleyWarBand, slot: int) -> String:
	var b := wb.band() if wb != null else null
	if b == null or b.living(slot).is_empty():
		return ""
	var s := b.summary(slot)
	var order := String(s["order"])
	var mood := "routed" if bool(s["routed"]) else String(s["morale_state"])
	var lines: Array = [word("line", {"with": word("with_you", {"count": count_word(int(s["members"]))}),
		"order": word("order_" + order), "morale": word("morale_" + mood)})]
	var down: Array = []
	var hurt: Array = []
	var frac := float(sec().get("hurt_frac", 0.45))
	for e: Dictionary in s["list"]:
		if bool(e["down"]):
			down.append(String(e["name"]))
		elif float(e["hp"]) < float(e["max_hp"]) * frac:
			hurt.append(String(e["name"]))
	var extra: Array = []
	if down.size() == 1:
		extra.append(word("down", {"name": down[0]}))
	elif down.size() == 2:
		extra.append(word("two_down", {"a": down[0], "b": down[1]}))
	elif down.size() > 2:
		extra.append(word("many_down", {"n": count_word(down.size())}))
	if hurt.size() == 1:
		extra.append(word("hurt", {"name": hurt[0]}))
	if int(s.get("owed", 0)) > 0:
		extra.append(word("owed", {"due": int(s["owed"])}))
	var ct := SellswordContract.contract(b, slot)
	if not ct.is_empty():
		extra.append(word("contract", {"company": String(SellswordContract.company(String(ct.company)).get("name", "")), "day": int(ct.end_day)}))
	if not extra.is_empty():
		lines.append(" ".join(PackedStringArray(extra)))
	return "\n".join(PackedStringArray(lines))


## Is the band fighting (a member closing on a foe, running, or the band routed)?
func band_fighting(wb: ValleyWarBand, slot: int) -> bool:
	var b := wb.band()
	if b == null:
		return false
	if b.is_routed(slot):
		return true
	for m: Dictionary in b.living(slot):
		var st := String(wb.body_of(slot, String(m["id"])).get("state", ""))
		if st == "engage" or st == "rout":
			return true
	return false


func tick_panel(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:282")
	var wb := host.get_node_or_null(ValleyWarBand.NODE_NAME) as ValleyWarBand
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:283")
	var txt := words_for(wb, slot) if wb != null else ""
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:284")
	panel_text = txt
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:285")
	var why := ""
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:286")
	if txt != "":
		var shouts := wb.shout_log.size()
		if _shouts_seen >= 0 and shouts > _shouts_seen:
			why = "key"
		_shouts_seen = shouts
		if foes_engaged(host, slot) or band_fighting(wb, slot):
			why = "fight"
		elif why == "" and txt != _shown_text:
			why = "change"
	else:
		_shouts_seen = wb.shout_log.size() if wb != null else -1
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:297")
	var was := shown
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:298")
	if why != "":
		_show_left = float(sec().get("show_s", 6.0))
	else:
		_show_left = maxf(0.0, _show_left - dt)
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:302")
	var want := txt != "" and _show_left > 0.0 and not _modal() and (wb == null or wb.hud_visible)
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:303")
	if want and (not was or txt != _shown_text):
		show_log.append({"why": why if why != "" else "change", "text": txt})
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:305")
	if txt != _shown_text and (want or txt == ""):
		_shown_text = txt
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:307")
	shown = want
	zzt = LoadTrace.zz(zzt, "valley_band_view.gd tick_panel:308")
	_draw(txt)


func _draw(txt: String) -> void:
	if _layer == null:
		if not shown:
			return
		_layer = CanvasLayer.new()
		_layer.name = "BandPanel"
		_layer.layer = 5
		add_child(_layer)
		_panel = PanelContainer.new()
		_panel.name = "BandWords"
		_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.position = Vector2(18.0, 190.0)
		_panel.add_theme_stylebox_override(&"panel", _Art.slice("hud_iron/wash", {content = Vector4(22, 8, 22, 8)}))
		_layer.add_child(_panel)
		_label = Label.new()
		_label.name = "BandLines"
		_label.add_theme_font_override(&"font", UiSkin.load_font(_Art.FONT_BODY))
		_label.add_theme_font_size_override(&"font_size", 18)
		_label.add_theme_color_override(&"font_color", INK)
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(_label)
	_label.text = txt
	_panel.visible = shown
	if shown:
		_panel.reset_size()


## The panel's node (tests read it): null until it first came up.
func panel_node() -> PanelContainer:
	return _panel
