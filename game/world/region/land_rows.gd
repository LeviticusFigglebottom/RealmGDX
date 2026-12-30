extends RefCounted
## The country's tables hold a row for each land (its ground's colours, its plants, what grows underfoot): a land a pack adds
## may bring its own rows. For one that does not, the row of the land its own file likes for a neighbour
## (`placement.adjacency.prefers`, the first that has one; with its pack off, by what the save kept of it) stands in, and the log says so: never the start town's looks in
## silence. Every land of the game's has its rows, so without packs a table is handed back as it is.

static var _said := {}
static var _lock := Mutex.new()            # looks and plants may ask from workers
## Tests only (the planted fault): true lends nothing, as before.
static var planted_off := false


## `doc` with a row in doc[key] for every id: the same dictionary when none is missing.
static func whole(doc: Dictionary, ids: Array, what: String, key := "biomes") -> Dictionary:
	var table: Dictionary = doc[key] if doc.get(key) is Dictionary else {}
	var lent := {}
	for id_v: Variant in ids:
		var id := String(id_v)
		if table.has(id) or lent.has(id) or planted_off or table.is_empty():
			continue
		var from := neighbour(id, table)
		if from != "":
			lent[id] = table[from]
			_lock.lock()
			var first := not _said.has(id + what)
			_said[id + what] = from
			_lock.unlock()
			if first:
				push_warning("The land '%s' brings no row for %s: those of its neighbour '%s' are used." % [id, what, from])
	if lent.is_empty():
		return doc
	var out := doc.duplicate()
	out[key] = table.merged(lent)
	return out


## The first land `id` likes beside it that `table` knows, "" when none.
static func neighbour(id: String, table: Dictionary) -> String:
	var reg: Variant = DataRoot.load_json(DataRoot.biomes_dir().path_join(id + ".json"))
	if not (reg is Dictionary):                    # its mod is off: what the journey kept of it
		reg = CultureRegistry.kept_land(id)
	var pl: Variant = (reg as Dictionary).get("placement")
	var adj: Variant = (pl as Dictionary).get("adjacency") if pl is Dictionary else null
	var likes: Variant = (adj as Dictionary).get("prefers") if adj is Dictionary else null
	for n: Variant in likes if likes is Array else []:
		if table.has(String(n)):
			return String(n)
	return ""


## What the log has been told: {id + what: the neighbour} (tests).
static func said() -> Dictionary:
	_lock.lock()
	var out := _said.duplicate()
	_lock.unlock()
	return out


## A land's own name, for a place no list names ("" when it has none).
static func name_of(id: String) -> String:
	var reg: Variant = DataRoot.load_json(DataRoot.biomes_dir().path_join(id + ".json")) if id.is_valid_filename() else null
	return String((reg as Dictionary).get("name", "")) if reg is Dictionary else ""
