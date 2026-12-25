class_name NamedFaces
extends RefCounted
## The faces of named people (people/data/named_faces.json): Marta looks like Marta in every world. A person
## dictionary that carries `named = <key>` gets that person's overrides on top of the look its seed drew.

const PATH := "res://people/data/named_faces.json"
static var _people := {}
static var _mutex := Mutex.new()


## Overrides for FigureSpec, {} for somebody the table does not know. Safe from worker threads.
static func of(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_mutex.lock()
	zzt = LoadTrace.zz(zzt, "named_faces.gd of:14")
	if _people.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_people = (d as Dictionary).get("people", {"": {}}) if d is Dictionary else {"": {}}
	zzt = LoadTrace.zz(zzt, "named_faces.gd of:17")
	_mutex.unlock()
	zzt = LoadTrace.zz(zzt, "named_faces.gd of:18")
	return _people.get(key, {})


static func keys() -> Array:
	var zzt := Time.get_ticks_usec()
	of("")
	zzt = LoadTrace.zz(zzt, "named_faces.gd keys:23")
	return _people.keys()
