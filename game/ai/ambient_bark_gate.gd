class_name AmbientBarkGate
extends RefCounted
## The one door between an AI line and the caption strip (AI spec 2.8, OVERHAUL_PREWORK caption ruling): at most ONE
## caption on screen, one line of at most 48 characters, always under the speaker's real name and never a role id,
## with a gap after the last caption, a cooldown per speaker and per line, a distance limit and a priority order.
##
## The strip itself belongs to the UI track (game/audio/caption_strip.gd). The gate does not edit it: it sets the
## strip's public `max_visible_captions` to 1 when bound, so captions pushed past the gate by other systems still
## cannot stack, and it listens to `caption_displayed` so an ambient bark waits its gap after ANY caption.

## A line was let through (cloud AU): who said it, what, and what `say` was given. FolkVoices puts a voice under it.
signal said(speaker: String, line: String, opts: Dictionary)

const ValleyNames := preload("res://people/valley_names.gd")
const PRIORITY_SFX := 0
const PRIORITY_BARK := 1
const PRIORITY_COMBAT := 2
const PRIORITY_DIALOGUE := 3

var max_chars := 48
var gap_after_caption_s := 6.0
var speaker_cooldown_s := 25.0
var same_line_cooldown_s := 40.0
var caption_radius_m := 12.0
var behind_radius_m := 6.0
var merchant_transaction_s := 20.0
var caption_life_s := 4.5
## Over-head labels (decision D-34): an ambient line from somebody within `label_radius_m` of the listener is written
## over the speaker's head (BarkLabel, upright, outlined) INSTEAD of on the strip, so the line shows once and the
## strip stays free. Off: every line goes to the strip.
var overhead_labels := true
var label_radius_m := 6.0
var labels_shown := 0
var _label: Label3D = null      # the over-head line that is up now (at most one; a strip caption takes it down)

var world_seed := 1
var now_s := 0.0
var shown := 0
var dropped := 0
var last_record: Dictionary = {}
var log: Array[Dictionary] = []          # every caption the gate let through (bounded), for tests and the caption log
var max_seen_visible := 0

var _doc: Dictionary = {}
var _role_ids: Dictionary = {}
var _strip: Object = null
var _speaker_last: Dictionary = {}
var _line_last: Dictionary = {}
var _road_names: Dictionary = {}    # entity id -> the road name it was given
var _road_taken: Dictionary = {}    # first names given out on the road this round (and the reserved ones)
var _reserved: Dictionary = {}      # first names of the valley's generated residents (reserve_names)
var _last_caption_end_s := -1000.0
var _current_priority := -1
var _current_until_s := -1000.0
var _pick_n := 0
## What the player has heard today (docs/cloud/x/VOICE.md): the session's LineMemory, bound by LivingValley for its
## local slot; else the gate keeps one of its own on `clock`'s day. No line twice in a day; a person with nothing new
## to say says nothing. `weather_fn` () -> String: the weather state now ("rain", "clear"...), for the line's tags.
var memory: LineMemory = null
var memory_slot := 0
var weather_fn: Callable = Callable()
## Cloud X rank: (resident key or "", entity id, role, age band, max chars, the moment's tags, where a road person is
## bound) -> a word in passing for who the player is (ValleyRegard.street_line), "" for a stranger. Unset: nothing changes.
var regard_line_fn: Callable = Callable()
var clock: Object = null                 # ValleyClock (day(), minute_of_day()) for a memory of the gate's own
var _own_memory := false


func _init(p_world_seed: int = 1) -> void:
	world_seed = p_world_seed
	_doc = AiData.load_doc("ambient_barks")
	var rules: Dictionary = _doc.get("rules", {}) as Dictionary
	max_chars = int(rules.get("max_chars", 48))
	gap_after_caption_s = float(rules.get("gap_after_caption_s", 6.0))
	speaker_cooldown_s = float(rules.get("speaker_cooldown_s", 25.0))
	same_line_cooldown_s = float(rules.get("same_line_cooldown_s", 40.0))
	caption_radius_m = float(rules.get("caption_radius_m", 12.0))
	behind_radius_m = float(rules.get("behind_camera_radius_m", 6.0))
	merchant_transaction_s = float(rules.get("merchant_transaction_s", 20.0))
	label_radius_m = float(rules.get("overhead_label_radius_m", 6.0))
	for r_v: Variant in (_doc.get("role_ids", []) as Array):
		_role_ids[String(r_v)] = true


func rules() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rules_q6()
	ValleyLife.QE("ambient_bark_gate.rules", _qt)
	return _qr


func rules_q6() -> Dictionary:
	return _doc.get("rules", {}) as Dictionary


## Binds the valley's caption strip (may be null in a headless test: the gate then only keeps its own log).
func bind_strip(strip: Object) -> void:
	var _qt := ValleyLife.QB()
	bind_strip_q6(strip)
	ValleyLife.QE("ambient_bark_gate.bind_strip", _qt)


func bind_strip_q6(strip: Object) -> void:
	_strip = strip if (strip != null and is_instance_valid(strip)) else null
	if _strip == null:
		return
	_strip.set(&"max_visible_captions", 1)
	# The strip only evicts when the next caption arrives; anything already stacked goes now.
	if _strip.has_method(&"visible_caption_count") and _strip.has_method(&"clear_captions") \
			and int(_strip.get(&"_active_captions").size() if _strip.get(&"_active_captions") is Array else 0) > 1:
		_strip.call(&"clear_captions")
	var life: Variant = _strip.get(&"caption_duration_s")
	if life is float or life is int:
		caption_life_s = float(life)
	if _strip.has_signal(&"caption_displayed") and not _strip.is_connected(&"caption_displayed", _on_any_caption):
		_strip.connect(&"caption_displayed", _on_any_caption)


func unbind() -> void:
	var _qt := ValleyLife.QB()
	unbind_q6()
	ValleyLife.QE("ambient_bark_gate.unbind", _qt)


func unbind_q6() -> void:
	if _strip != null and is_instance_valid(_strip) and _strip.is_connected(&"caption_displayed", _on_any_caption):
		_strip.disconnect(&"caption_displayed", _on_any_caption)
	_strip = null


## True while an over-head line is up.
func label_visible() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = label_visible_q6()
	ValleyLife.QE("ambient_bark_gate.label_visible", _qt)
	return _qr


func label_visible_q6() -> bool:
	return _label != null and is_instance_valid(_label) and not _label.is_queued_for_deletion()


## One line on screen: whatever goes to the strip takes the over-head line down.
func _drop_label() -> void:
	var _qt := ValleyLife.QB()
	_drop_label_q6()
	ValleyLife.QE("ambient_bark_gate._drop_label", _qt)


func _drop_label_q6() -> void:
	if _label != null and is_instance_valid(_label) and not _label.is_queued_for_deletion():
		_label.queue_free()
	_label = null


func _on_any_caption(_record: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_any_caption_q6(_record)
	ValleyLife.QE("ambient_bark_gate._on_any_caption", _qt)


func _on_any_caption_q6(_record: Dictionary) -> void:
	_drop_label()
	# A caption from anywhere (a shop, the combat feel line) starts the ambient gap too.
	_last_caption_end_s = maxf(_last_caption_end_s, now_s + caption_life_s)


func tick(dt: float) -> void:
	var _qt := ValleyLife.QB()
	tick_q6(dt)
	ValleyLife.QE("ambient_bark_gate.tick", _qt)


func tick_q6(dt: float) -> void:
	now_s += dt
	var n := visible_count()
	if n > max_seen_visible:
		max_seen_visible = n


func visible_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = visible_count_q6()
	ValleyLife.QE("ambient_bark_gate.visible_count", _qt)
	return _qr


func visible_count_q6() -> int:
	if _strip != null and is_instance_valid(_strip) and _strip.has_method(&"visible_caption_count"):
		return int(_strip.call(&"visible_caption_count"))
	return 1 if now_s < _current_until_s else 0


## Whether an ambient line would be let through now (cloud WE: nobody spends a line of the day on a taken strip).
func has_room() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_room_q6()
	ValleyLife.QE("ambient_bark_gate.has_room", _qt)
	return _qr


func has_room_q6() -> bool:
	return visible_count() == 0 and now_s >= _current_until_s and now_s >= _last_caption_end_s + gap_after_caption_s


## A role id, a placeholder or nothing is never a caption speaker.
func is_real_name(speaker: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_real_name_q6(speaker)
	ValleyLife.QE("ambient_bark_gate.is_real_name", _qt)
	return _qr


func is_real_name_q6(speaker: String) -> bool:
	var s := speaker.strip_edges()
	if s.length() < 2 or _role_ids.has(s.to_lower()):
		return false
	if s.contains("_") or s.contains("(") or s == s.to_lower():
		return false
	return true


## Asks to show `text` under `speaker`. opts: priority (PRIORITY_*), speaker_pos + listener_pos + listener_forward
## (Vector3, the distance rule), line_id (cooldown key; defaults to the text), cue (StringName), is_dialogue,
## head_node (Node3D the speaker is drawn by) + head_height (metres): where an over-head label hangs.
## Returns true when the line was shown (on the strip, or over the speaker's head).
func say(speaker: String, text: String, opts: Dictionary = {}) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = say_q6(speaker, text, opts)
	ValleyLife.QE("ambient_bark_gate.say", _qt)
	return _qr


func say_q6(speaker: String, text: String, opts: Dictionary = {}) -> bool:
	var sp := speaker.strip_edges()
	var line := BarkLabel.spoken(text) if text.contains("*") else text.strip_edges()     # an action is acted, not said
	var priority := int(opts.get("priority", PRIORITY_BARK))
	if line.is_empty() or not is_real_name(sp):
		dropped += 1
		return false
	if ("%s: %s" % [sp, line]).length() > max_chars or line.contains("\n"):
		dropped += 1
		return false
	if opts.has("speaker_pos") and opts.has("listener_pos"):
		var sp_pos: Vector3 = opts["speaker_pos"]
		var l_pos: Vector3 = opts["listener_pos"]
		var to := sp_pos - l_pos
		var dist := to.length()
		var fwd: Vector3 = opts.get("listener_forward", Vector3.ZERO)
		var in_front := fwd == Vector3.ZERO or to.normalized().dot(fwd.normalized()) > 0.0
		if dist > caption_radius_m or (not in_front and dist > behind_radius_m):
			dropped += 1
			return false
	var near_m := INF
	if opts.has("speaker_pos") and opts.has("listener_pos"):
		near_m = (opts["speaker_pos"] as Vector3).distance_to(opts["listener_pos"] as Vector3)
	var busy := visible_count() > 0 or now_s < _current_until_s
	if priority <= PRIORITY_BARK:
		# Ambient lines never interrupt, and wait their gap after the last caption has left.
		# "exchange": a line of a talk between two people (cloud MQ, ValleyMatters): the answer follows the line it answers,
		# without the gap and the speaker's rest; it still never interrupts.
		var talk := bool(opts.get("exchange", false))
		if busy or (not talk and now_s < _last_caption_end_s + gap_after_caption_s):
			dropped += 1
			return false
		if not talk and now_s < float(_speaker_last.get(sp, -1000.0)) + speaker_cooldown_s:
			dropped += 1
			return false
		var lid := String(opts.get("line_id", line))
		if now_s < float(_line_last.get(lid, -1000.0)) + same_line_cooldown_s:
			dropped += 1
			return false
		_line_last[lid] = now_s
	elif busy and priority <= _current_priority:
		# Same or lower priority than what is up: dropped, never queued.
		dropped += 1
		return false
	_speaker_last[sp] = now_s
	_current_priority = priority
	_current_until_s = now_s + caption_life_s
	_last_caption_end_s = _current_until_s
	shown += 1
	var head_v: Variant = opts.get("head_node", null)
	var overhead := overhead_labels and priority <= PRIORITY_BARK and near_m <= label_radius_m \
		and typeof(head_v) == TYPE_OBJECT and is_instance_valid(head_v) and head_v is Node3D and (head_v as Node3D).is_inside_tree()
	last_record = {"speaker": sp, "text": line, "priority": priority, "t": now_s, "overhead": overhead}
	log.append(last_record)
	if log.size() > 64:
		log.pop_front()
	said.emit(sp, line, opts)
	if overhead:
		# Parented to the speaker's own rig, so it walks with them and leaves with them.
		labels_shown += 1
		_drop_label()
		_label = BarkLabel.spawn(head_v as Node3D, Vector3(0.0, float(opts.get("head_height", 1.7)), 0.0), line, caption_life_s, 20, sp.hash())
		return true
	_drop_label()
	if _strip != null and is_instance_valid(_strip) and _strip.has_method(&"push_caption"):
		var cue: StringName = opts.get("cue", &"bark_ambient")
		if priority > PRIORITY_BARK and _strip.has_method(&"clear_captions"):
			_strip.call(&"clear_captions")
		_strip.call(&"push_caption", cue, line, SoundBank.BUS_VOICE, sp, bool(opts.get("is_dialogue", priority >= PRIORITY_DIALOGUE)))
	return true


## One transaction bark per merchant per 20 s (spec 2.8), under the merchant's name.
func say_transaction(merchant_name: String, text: String, opts: Dictionary = {}) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = say_transaction_q6(merchant_name, text, opts)
	ValleyLife.QE("ambient_bark_gate.say_transaction", _qt)
	return _qr


func say_transaction_q6(merchant_name: String, text: String, opts: Dictionary = {}) -> bool:
	var key := "txn:" + merchant_name
	if now_s < float(_line_last.get(key, -1000.0)) + merchant_transaction_s:
		dropped += 1
		return false
	var o := opts.duplicate()
	o["line_id"] = key
	return say(merchant_name, text, o)


## Picks a line for an activity (or a greeting for the hour when the activity has none) that fits under `speaker`,
## one the player has not heard today and that suits the weather and the hour; "" when there is none.
func pick_line(speaker: String, activity: String, hour_f: float, entity_id: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = pick_line_q6(speaker, activity, hour_f, entity_id)
	ValleyLife.QE("ambient_bark_gate.pick_line", _qt)
	return _qr


func pick_line_q6(speaker: String, activity: String, hour_f: float, entity_id: int) -> String:
	var pool: Array = ((_doc.get("by_activity", {}) as Dictionary).get(activity, []) as Array).duplicate()
	var greet: Dictionary = _doc.get("greetings", {}) as Dictionary
	var band := LineMemory.time_band(int(hour_f * 60.0))
	pool.append_array(greet.get(band, []) as Array)
	return _pick_fitting(speaker, pool, entity_id, _moment(band), {})


## A road person's line: by who they are (`group_type`) and where they are bound (`road`, and `s_dir` > 0 walking
## away from town: the road's far end; else the town).
func pick_road_line(speaker: String, group_type: String, entity_id: int, road := "", s_dir := 1.0) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = pick_road_line_q6(speaker, group_type, entity_id, road, s_dir)
	ValleyLife.QE("ambient_bark_gate.pick_road_line", _qt)
	return _qr


func pick_road_line_q6(speaker: String, group_type: String, entity_id: int, road := "", s_dir := 1.0) -> String:
	var ends: Dictionary = _doc.get("road_ends", {}) as Dictionary
	var out: Dictionary = ends.get("out", {}) as Dictionary
	var to := String(ends.get("in", "town")) if s_dir < 0.0 else String(out.get(road, out.get("", "the next town")))
	var band := LineMemory.time_band(int(clock.call(&"minute_of_day")) if clock != null else 720)
	if regard_line_fn.is_valid():
		var rl := String(regard_line_fn.call("", entity_id, group_type, "adult", max_chars - speaker.length() - 2, _moment(band), to))
		if rl != "":
			return rl
	return _pick_fitting(speaker, ((_doc.get("road", {}) as Dictionary).get(group_type, []) as Array), entity_id, _moment(band), {"to": to})


## What a resident passing the player says of who he is ("" = nothing: they speak of their work or the hour).
func regard_line(speaker: String, key: String, entity_id: int, role: String, age: String, hour_f: float) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = regard_line_q6(speaker, key, entity_id, role, age, hour_f)
	ValleyLife.QE("ambient_bark_gate.regard_line", _qt)
	return _qr


func regard_line_q6(speaker: String, key: String, entity_id: int, role: String, age: String, hour_f: float) -> String:
	if not regard_line_fn.is_valid():
		return ""
	return String(regard_line_fn.call(key, entity_id, role, age, max_chars - speaker.length() - 2, _moment(LineMemory.time_band(int(hour_f * 60.0))), ""))


## The moment's tags: the weather (weather_fn) and the hour's band.
func _moment(band: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _moment_q6(band)
	ValleyLife.QE("ambient_bark_gate._moment", _qt)
	return _qr


func _moment_q6(band: String) -> Array:
	var ws := String(weather_fn.call()) if weather_fn.is_valid() else "clear"
	var tags := LineMemory.moment_tags(ws, 720)
	tags[tags.size() - 1] = band
	return tags


## The memory the gate picks through: the bound one, else its own on `clock`'s day.
func line_memory() -> LineMemory:
	var _qt := ValleyLife.QB()
	var _qr: LineMemory = line_memory_q6()
	ValleyLife.QE("ambient_bark_gate.line_memory", _qt)
	return _qr


func line_memory_q6() -> LineMemory:
	if memory == null:
		memory = LineMemory.new()
		memory.world_seed = world_seed
		_own_memory = true
	if _own_memory:
		memory.day = int(clock.call(&"day")) if clock != null else 0
	return memory


func _pick_fitting(speaker: String, pool: Array, entity_id: int, tags: Array, fill: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pick_fitting_q6(speaker, pool, entity_id, tags, fill)
	ValleyLife.QE("ambient_bark_gate._pick_fitting", _qt)
	return _qr


func _pick_fitting_q6(speaker: String, pool: Array, entity_id: int, tags: Array, fill: Dictionary) -> String:
	var fits: Array = []
	for l_v: Variant in pool:
		var l := _fill(String(LineMemory.norm(l_v)["t"]), fill)
		if ("%s: %s" % [speaker, l]).length() <= max_chars and now_s >= float(_line_last.get(l, -1000.0)) + same_line_cooldown_s:
			fits.append(l_v)
	if fits.is_empty():
		return ""
	_pick_n += 1
	var r := line_memory().pick(memory_slot, "ambient", fits, {"tags": tags, "speaker": entity_id, "quiet_when_spent": true})
	return _fill(String(r.get("text", "")), fill)


static func _fill(t: String, fill: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _fill_q6(t, fill)
	ValleyLife.QE("ambient_bark_gate._fill", _qt)
	return _qr


static func _fill_q6(t: String, fill: Dictionary) -> String:
	for k: String in fill:
		t = t.replace("{%s}" % k, String(fill[k]))
	return t


## A name for a road person: never a role id (spec: "a real speaker name"), never a hand-written valley person's first
## name, and not a first name another road person or a generated resident already has while the pool lasts
## (ValleyNames; when every given name is out, the round starts again). The same entity keeps its name.
func road_name(entity_id: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = road_name_q6(entity_id)
	ValleyLife.QE("ambient_bark_gate.road_name", _qt)
	return _qr


func road_name_q6(entity_id: int) -> String:
	if _road_names.has(entity_id):
		return String(_road_names[entity_id])
	var names: Dictionary = _doc.get("road_names", {}) as Dictionary
	var given: Array = names.get("given", ["Aldous"]) as Array
	var family: Array = names.get("family", ["Reeve"]) as Array
	var gi := RealmRng.draw_int_range(world_seed, entity_id, RealmRng.STREAM_GEN_NAME, 0, 0, 0, maxi(0, given.size() - 1))
	var free := 0
	for g_v: Variant in given:
		if not ValleyNames.hand_first_names().has(String(g_v)) and not _road_taken.has(String(g_v)):
			free += 1
	if free == 0:
		_road_taken = _reserved.duplicate()
	var g := ValleyNames.pick(given, gi, _road_taken)
	var f := String(RealmRng.pick_from(family, world_seed, entity_id, RealmRng.STREAM_GEN_NAME, 1, 0))
	var nm := "%s %s" % [g, f]
	_road_names[entity_id] = nm
	return nm


## First names already worn in the valley by generated people (the residents' name pools): road names keep off them.
func reserve_names(full_names: Array) -> void:
	var _qt := ValleyLife.QB()
	reserve_names_q6(full_names)
	ValleyLife.QE("ambient_bark_gate.reserve_names", _qt)


func reserve_names_q6(full_names: Array) -> void:
	for n_v: Variant in full_names:
		var f := ValleyNames.first_of(String(n_v))
		_reserved[f] = true
		_road_taken[f] = true
