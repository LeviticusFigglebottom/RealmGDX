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

var host: LivingValley = null
var file := ""                         # this sitting's save path (its log stands beside it); "" until the first writing
var _was_on := false
var _last_ms := -1
var _look := 0.0
var _coin_t := 0.0
var _write_t := 0.0
var _seq := -1
var _defeats := -1
var _warrant := 0


static func of(valley: LivingValley) -> ValleyPlayLog:
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd of:30")
	if n is ValleyPlayLog:
		return n as ValleyPlayLog
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd of:32")
	var o := ValleyPlayLog.new()
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd of:33")
	o.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd of:34")
	o.host = valley
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd of:35")
	o.process_mode = Node.PROCESS_MODE_ALWAYS
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd of:36")
	valley.add_child(o)
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd of:37")
	return o


func is_on() -> bool:
	var zzt := Time.get_ticks_usec()
	return host.prefs_store != null and bool(host.prefs_store.get_pref(host.local_slot, PREF))


## Where the log stands (or would): the file of this sitting, for the line in Settings.
func place() -> String:
	var zzt := Time.get_ticks_usec()
	return BalanceTelemetryLog.sidecar_path_for(_save_path())


func _save_path() -> String:
	var zzt := Time.get_ticks_usec()
	if file == "":
		var am := host.autosave_manager
		var wid := host.session.game_session.world_id if host.session != null and host.session.game_session != null else ""
		var dir := String(am.resolve_world_dir(wid).get("path", "")) if am != null else ""
		if dir == "":
			return ""
		var t := Time.get_datetime_dict_from_system()
		file = dir.path_join("play_%04d-%02d-%02d_%02d%02d%02d%s" % [t.year, t.month, t.day, t.hour, t.minute, t.second, SaveGame.SAVE_EXT])
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _save_path:58")
	return file


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var on := is_on()
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:63")
	var log := host.session.telemetry if host.session != null else null
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:64")
	if log == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:66")
	if on != _was_on:
		if on:
			_begin(log)
		else:
			write()                     # what was kept while it was on stays; nothing more is
			log.set_enabled(false)
		_was_on = on
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:73")
	if not on:
		return
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:75")
	log.set_enabled(true)
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:76")
	var now := Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:77")
	var gone := now - _last_ms
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:78")
	_last_ms = now
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:79")
	log.record_play_time(host.local_slot, gone, "paused" if get_tree().paused or (host.pause_menu != null and host.pause_menu.visible) else "indoors" if gone > AWAY_MS else "play")
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:80")
	_look += dt
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:81")
	_coin_t += dt
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:82")
	_write_t += dt
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:83")
	if _look >= LOOK_EVERY_S:
		_look = 0.0
		_watch(log)
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:86")
	if _coin_t >= COIN_EVERY_S:
		_coin_t = 0.0
		log.record_balance(host.local_slot, _sim_s(), _coin())
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _process:89")
	if _write_t >= WRITE_EVERY_S:
		_write_t = 0.0
		write()


func _begin(log: BalanceTelemetryLog) -> void:
	var zzt := Time.get_ticks_usec()
	log.set_enabled(true)
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:96")
	log.world_seed = host.session.world_seed
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:97")
	log.preset_name = host.session.preset_name
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:98")
	_last_ms = Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:99")
	_seq = _deed_seq()
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:100")
	_defeats = _defeat_rows().size()
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:101")
	_warrant = _warrant_now()                # what was afoot before it was switched on is no news to it
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:102")
	_coin_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:103")
	_write_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:104")
	log.record_balance(host.local_slot, _sim_s(), _coin())
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _begin:105")
	write()


## New deeds, warrants and defeats since the last look.
func _watch(log: BalanceTelemetryLog) -> void:
	var zzt := Time.get_ticks_usec()
	var sl := host.local_slot
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _watch:111")
	var dl := host.session.deeds as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _watch:112")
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
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _watch:127")
	var rows := _defeat_rows()
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _watch:128")
	for i in range(_defeats, rows.size()):
		if int((rows[i] as Dictionary).get("slot", -1)) == sl:
			log.record_defeat(sl, _sim_s(), String((rows[i] as Dictionary).get("outcome", "")))
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _watch:131")
	_defeats = rows.size()


func write() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var log := host.session.telemetry if host.session != null else null
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd write:136")
	var p := _save_path()
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd write:137")
	if log == null or not log.enabled or p == "":
		return {"ok": false, "written": false}
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd write:139")
	return log.flush_sidecar(p)


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	finish()


## The journey is being left: the last of it is written.
func finish() -> void:
	var zzt := Time.get_ticks_usec()
	if _was_on and host != null and host.session != null and host.session.telemetry != null:
		if WorldParking.is_parked(host):      # he left from behind the door: that time was played too
			host.session.telemetry.record_play_time(host.local_slot, Time.get_ticks_msec() - _last_ms, "indoors")
		write()
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd finish:152")
	_was_on = false


func _sim_s() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.session.chronicle.call(&"get_tick")) * 60


func _coin() -> int:
	var zzt := Time.get_ticks_usec()
	return host.session.surfaces.coin_of(host.local_slot) if host.session.surfaces != null else 0


func _warrant_now() -> int:
	var zzt := Time.get_ticks_usec()
	var dl := host.session.deeds as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _warrant_now:165")
	return int((dl.arrest_goal(host.local_slot) as Dictionary).get("cause", 0)) if dl != null and dl.store != null else 0


func _deed_seq() -> int:
	var zzt := Time.get_ticks_usec()
	var dl := host.session.deeds as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _deed_seq:170")
	return int((dl.log.back() as Dictionary).get("seq", 0)) if dl != null and not dl.log.is_empty() else 0


func _defeat_rows() -> Array:
	var zzt := Time.get_ticks_usec()
	var v: Variant = host.session.journey.get("defeats", []) if host.session.journey is Dictionary else []
	zzt = LoadTrace.zz(zzt, "valley_play_log.gd _defeat_rows:175")
	return v as Array if v is Array else []
