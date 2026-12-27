class_name ValleyPlayLog
extends Node
## The opt-in play log of the walked valley (docs/GAPS.md G-40): with "Keep a Play Log" switched on in Settings, this
## sitting's file beside the journey's saves says how long was played, what was lost, what the purse held over time and
## how soon the world answered. Off (the default) it counts nothing and writes nothing. The numbers and the file's format
## are BalanceTelemetryLog's (the session's); this node only feeds it from the live scene and has it written.
## Not saved, not in the world's hash, never sent anywhere.

const NODE_NAME := "ValleyPlayLog"
const PREF := "records.play_log"
const COIN_EVERY_S := 60.0
const WRITE_EVERY_S := 60.0
const LOOK_EVERY_S := 0.5
const AWAY_MS := 1500                  # no frame for this long: the valley stood parked behind a door
const SPIKE_MS := 50.0                 # Playtest 3 F1: capture hitches >= 50 ms
const FREEZE_LOG_MS := 250.0           # print one compact line to session log on >= 250 ms freezes
const MAX_SPIKES := 64

static var recent_spikes: Array[Dictionary] = []

var host: LivingValley = null
var file := ""                         # this sitting's save path (its log stands beside it); "" until the first writing
var _was_on := false
var _last_ms := -1
var _spike_last_ms := -1
var _warmup_frames := 0
var _look := 0.0
var _coin_t := 0.0
var _write_t := 0.0
var _seq := -1
var _defeats := -1
var _warrant := 0


static func of(valley: LivingValley) -> ValleyPlayLog:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is ValleyPlayLog:
		return n as ValleyPlayLog
	var o := ValleyPlayLog.new()
	o.name = NODE_NAME
	o.host = valley
	o.process_mode = Node.PROCESS_MODE_ALWAYS
	valley.add_child(o)
	return o


func is_on() -> bool:
	return host.prefs_store != null and bool(host.prefs_store.get_pref(host.local_slot, PREF))


## Where the log stands (or would): the file of this sitting, for the line in Settings.
func place() -> String:
	return BalanceTelemetryLog.sidecar_path_for(_save_path())


func _save_path() -> String:
	if file == "":
		var am := host.autosave_manager
		var wid := host.session.game_session.world_id if host.session != null and host.session.game_session != null else ""
		var dir := String(am.resolve_world_dir(wid).get("path", "")) if am != null else ""
		if dir == "":
			return ""
		var t := Time.get_datetime_dict_from_system()
		file = dir.path_join("play_%04d-%02d-%02d_%02d%02d%02d%s" % [t.year, t.month, t.day, t.hour, t.minute, t.second, SaveGame.SAVE_EXT])
	return file


## Lightweight in-memory frame-spike recorder (zero allocation below SPIKE_MS, zero disk I/O when play_log is off).
static func note_spike(ms: float, scene: String, cause: String = "", print_freeze := true) -> void:
	if ms < SPIKE_MS:
		return
	var entry := {"t_ms": Time.get_ticks_msec(), "ms": snappedf(ms, 0.1), "scene": scene, "cause": cause}
	recent_spikes.append(entry)
	if recent_spikes.size() > MAX_SPIKES:
		recent_spikes.remove_at(0)
	if print_freeze and ms >= FREEZE_LOG_MS and DisplayServer.get_name() != "headless":
		print("[FRAME_SPIKE] scene=%s ms=%.1f cause=%s" % [scene, ms, cause])


func _spike_context() -> String:
	if host == null:
		return ""
	var tags: PackedStringArray = []
	if host.pause_menu != null and host.pause_menu.visible:
		tags.append("pause")
	var ce: Variant = host.get(&"combat_encounters")
	if ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat") and bool((ce as Object).call(&"is_player_in_combat", host.local_slot)):
		tags.append("combat")
	if bool(host.get(&"_in_dungeon")):
		tags.append("dungeon")
	return ",".join(tags) if not tags.is_empty() else "roam"


func _process(dt: float) -> void:
	var now_all := Time.get_ticks_msec()
	_warmup_frames += 1
	if _spike_last_ms >= 0 and _warmup_frames > 5:
		var frame_ms := float(now_all - _spike_last_ms)
		if frame_ms >= SPIKE_MS and frame_ms <= float(AWAY_MS):
			var cause := _spike_context()
			note_spike(frame_ms, "valley", cause)
			var log_sp := host.session.telemetry if host.session != null else null
			if log_sp != null and log_sp.enabled:
				log_sp.record_frame_spike(host.local_slot, _sim_s(), frame_ms, "valley", cause)
	_spike_last_ms = now_all
	var on := is_on()
	var log := host.session.telemetry if host.session != null else null
	if log == null:
		return
	if on != _was_on:
		if on:
			_begin(log)
		else:
			write()                     # what was kept while it was on stays; nothing more is
			log.set_enabled(false)
		_was_on = on
	if not on:
		return
	log.set_enabled(true)
	var gone := now_all - _last_ms
	_last_ms = now_all
	log.record_play_time(host.local_slot, gone, "paused" if get_tree().paused or (host.pause_menu != null and host.pause_menu.visible) else "indoors" if gone > AWAY_MS else "play")
	_look += dt
	_coin_t += dt
	_write_t += dt
	if _look >= LOOK_EVERY_S:
		_look = 0.0
		_watch(log)
	if _coin_t >= COIN_EVERY_S:
		_coin_t = 0.0
		log.record_balance(host.local_slot, _sim_s(), _coin())
	if _write_t >= WRITE_EVERY_S:
		_write_t = 0.0
		write()


func _begin(log: BalanceTelemetryLog) -> void:
	log.set_enabled(true)
	log.world_seed = host.session.world_seed
	log.preset_name = host.session.preset_name
	_last_ms = Time.get_ticks_msec()
	_seq = _deed_seq()
	_defeats = _defeat_rows().size()
	_warrant = _warrant_now()                # what was afoot before it was switched on is no news to it
	_coin_t = 0.0
	_write_t = 0.0
	log.record_balance(host.local_slot, _sim_s(), _coin())
	write()


## New deeds, warrants and defeats since the last look.
func _watch(log: BalanceTelemetryLog) -> void:
	var sl := host.local_slot
	var dl := host.session.deeds as ValleyDeeds
	if dl != null and dl.store != null:
		var s := _deed_seq()
		if s != _seq:
			for rec: Dictionary in dl.log:
				if int(rec.get("seq", 0)) > _seq and int(rec.get("slot", -1)) == sl:
					var kind := String(rec.get("kind", ""))
					if String(rec.get("chronicle", "")) != "" and bool(rec.get("chronicle_ok", false)):
						log.record_deed_consequence(sl, _sim_s(), kind, "the world changed")
					elif not (rec.get("witnesses", []) as Array).is_empty():
						log.record_deed_consequence(sl, _sim_s(), kind, "seen")
			_seq = s
		var cause := _warrant_now()
		if cause != 0 and cause != _warrant:
			log.record_deed_consequence(sl, _sim_s(), "", "the watch comes")
		_warrant = cause
	var rows := _defeat_rows()
	for i in range(_defeats, rows.size()):
		if int((rows[i] as Dictionary).get("slot", -1)) == sl:
			log.record_defeat(sl, _sim_s(), String((rows[i] as Dictionary).get("outcome", "")))
	_defeats = rows.size()


func write() -> Dictionary:
	var log := host.session.telemetry if host.session != null else null
	var p := _save_path()
	if log == null or not log.enabled or p == "":
		return {"ok": false, "written": false}
	return log.flush_sidecar(p)


func _exit_tree() -> void:
	finish()


## The journey is being left: the last of it is written.
func finish() -> void:
	if _was_on and host != null and host.session != null and host.session.telemetry != null:
		if WorldParking.is_parked(host):      # he left from behind the door: that time was played too
			host.session.telemetry.record_play_time(host.local_slot, Time.get_ticks_msec() - _last_ms, "indoors")
		write()
	_was_on = false


func _sim_s() -> int:
	return int(host.session.chronicle.call(&"get_tick")) * 60


func _coin() -> int:
	return host.session.surfaces.coin_of(host.local_slot) if host.session.surfaces != null else 0


func _warrant_now() -> int:
	var dl := host.session.deeds as ValleyDeeds
	return int((dl.arrest_goal(host.local_slot) as Dictionary).get("cause", 0)) if dl != null and dl.store != null else 0


func _deed_seq() -> int:
	var dl := host.session.deeds as ValleyDeeds
	return int((dl.log.back() as Dictionary).get("seq", 0)) if dl != null and not dl.log.is_empty() else 0


func _defeat_rows() -> Array:
	var v: Variant = host.session.journey.get("defeats", []) if host.session.journey is Dictionary else []
	return v as Array if v is Array else []
