class_name AiData
extends RefCounted
## Loads the AI design data in data/ai/*.json (through DataRoot, so an exported build reads the folder beside the exe).
## Layered: when a theme override or a data pack touches a file, DataPacks supplies the merged document
## (docs/prod/packs/DESIGN.md); with nothing layered the file is read exactly as before.
## One parse per file per run; every reader gets the same Dictionary and must treat it as read-only.

static var _cache: Dictionary = {}
static var version := 0              # goes up when the documents are read anew: who keeps a table of one asks here
## Workers read this too: a cache several threads write without a lock is freed twice or read half made.
static var _lock := Mutex.new()


static func load_doc(id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = load_doc_q3(id)
	ValleyLife.QE("ai_data.load_doc", _qt)
	return _qr


static func load_doc_q3(id: String) -> Dictionary:
	_lock.lock()
	var d := _load_locked(id)
	_lock.unlock()
	return d


static func _load_locked(id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _load_locked_q3(id)
	ValleyLife.QE("ai_data._load_locked", _qt)
	return _qr


static func _load_locked_q3(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id] as Dictionary
	var path := DataRoot.dir().path_join("ai").path_join(id + ".json")
	var doc: Dictionary = {}
	var rel := "ai/" + id + ".json"
	if DataPacks.has_overlay(rel):
		# A theme override or an enabled data pack touches this file: take the layered document.
		var merged: Variant = DataPacks.load_json(rel)
		if merged is Dictionary:
			doc = merged as Dictionary
	else:
		var f := FileAccess.open(path, FileAccess.READ)
		if is_instance_valid(f):
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				doc = parsed as Dictionary
	if doc.is_empty():
		push_error("AiData: cannot read %s" % path)
	_cache[id] = doc
	return doc


static func clear_cache() -> void:
	var _qt := ValleyLife.QB()
	clear_cache_q3()
	ValleyLife.QE("ai_data.clear_cache", _qt)


static func clear_cache_q3() -> void:
	_lock.lock()
	_cache.clear()
	version += 1
	_lock.unlock()


## "HH:MM" -> minute of day.
static func parse_hm(s: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = parse_hm_q3(s)
	ValleyLife.QE("ai_data.parse_hm", _qt)
	return _qr


static func parse_hm_q3(s: String) -> int:
	var p := s.split(":")
	if p.size() != 2:
		return 0
	return posmod(int(p[0]) * 60 + int(p[1]), 1440)


## [start, end) on a 24-hour clock; a window may wrap past midnight.
static func in_window(minute: int, start: int, end: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = in_window_q3(minute, start, end)
	ValleyLife.QE("ai_data.in_window", _qt)
	return _qr


static func in_window_q3(minute: int, start: int, end: int) -> bool:
	if start <= end:
		return minute >= start and minute < end
	return minute >= start or minute < end


static func v2(a: Variant, fallback := Vector2.ZERO) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = v2_q3(a, fallback)
	ValleyLife.QE("ai_data.v2", _qt)
	return _qr


static func v2_q3(a: Variant, fallback := Vector2.ZERO) -> Vector2:
	if a is Array and (a as Array).size() >= 2:
		return Vector2(float(a[0]), float(a[1]))
	return fallback


## A stable 63-bit id for a string key (RealmRng entity ids).
static func key_id(key: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = key_id_q3(key)
	ValleyLife.QE("ai_data.key_id", _qt)
	return _qr


static func key_id_q3(key: String) -> int:
	return RealmRng.hash_string(key) & 0x7FFFFFFFFFFFFFFF
