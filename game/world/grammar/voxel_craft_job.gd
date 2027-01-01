extends RefCounted
## Grows every unique voxel prefab of a site plan on worker threads (each task owns its volume and reads only the
## shared palette). ValleyLandscapeBuilder.prepare() starts it before the terrain is built, so the two share the
## cores; VoxelOverworld waits for it and merges the prefabs into chunks.
## Buildings (the cottage grammar and the M4 builders, 4 to 10 s each) are kept on disk after their grammar has run:
## `user://cache/craft_<key>.bin` holds the volume and a little JSON, the key being a hash of every script under
## res://world, the biome, culture and structure data, and the prefab's kind and seed. A hit skips the grammar;
## mesh and collision are still built from the volume. REALM_NO_FIELD_CACHE=1 turns it off.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const _Shipped := preload("res://core/shipped_cache.gd")
const _Dwellers := preload("res://world/grammar/home_dwellers.gd")
const _DressProps := preload("res://world/settlement/dress/dress_props.gd")
const CACHE_DIR := "user://cache"
const CACHE_PREFIX := "craft_"
const CACHE_MAGIC := 0x43524631          # "CRF1"
const CACHE_KEEP_BYTES := 1 << 30         # the grown houses kept on disk (a country's are about 220 MB)
const USED_EVERY_S := 86400               # a file's date is its last use, to the day

var craft: Craft
var keys: Array = []            # "kind|type|seed"
var built: Array = []           # prefab per key (with grow_ms)
var cache_hits := 0
var pf_hits := 0                # P1 perf: prefabs read finished (mesh arrays and all) from the prefab cache
var _specs: Array = []
var _grp := -1
var _src_hash := ""
var _hits_mutex := Mutex.new()
var _ready: Array[int] = []     # P1 perf: indices of built[] finished since the last take_ready() (under _hits_mutex)


static func key_of(site: Dictionary) -> String:
	return "%s|%s|%d%s%s%s" % [site["kind"], site["type"], int(site["seed"]), style_tag(site), _Dwellers.tag(site), RoomsSwitch.tag(site)]


## A part may carry `style` {culture, biome, wealth} (region settlements, SETTLEMENTS.md): it goes into the grammar's
## ctx and into the keys. A part without one (all of Belorgard's) keys and grows exactly as before.
static func style_tag(site: Dictionary) -> String:
	var st: Variant = site.get("style")
	if not (st is Dictionary) or (st as Dictionary).is_empty():
		return ""
	var d: Dictionary = st
	var tag := "|%s|%s|%d" % [String(d.get("culture", "")), String(d.get("biome", "")), int(d.get("wealth", 1))]
	var lk: Variant = d.get("look")
	if lk is Dictionary and not (lk as Dictionary).is_empty():
		tag += "|%s/%s" % [String((lk as Dictionary).get("walls", "")), String((lk as Dictionary).get("roof", ""))]   # a house's look (SETTLEMENTS.md 18)
	if String(d.get("variant", "")) != "":
		tag += "|v:%s" % String(d["variant"])         # a builder variant (a town wall's plain run, SETTLEMENTS.md 20)
	if d.get("k") is Dictionary:
		tag += LookKnobs.tag(d["k"])                  # New Journey look rules moved off their defaults
	if int(d.get("eaves", 0)) > 0:
		tag += "|e"                                  # no lawn under the eaves (VoxelCraft._no_lawn)
	if int(d.get("grain", 0)) > 0:
		tag += "|g"                                  # boards and washed walls in long tones, not speckled (WallGrain)
	if int(d.get("spots", 0)) > 0:
		tag += "|sp"                                 # says where a household's own things may stand (HomeSpots)
	if String(d.get("state", "")) != "":
		tag += "|s:%s" % String(d["state"])           # a burnt shell in a sacked quarter (SETTLEMENTS.md 21)
	return tag


func start(sites: Array) -> void:
	craft = Craft.new()
	ThemeTown.pack()                # B5: read here, before the workers ask (nothing for the default theme)
	_src_hash = _sources_hash()
	if _src_hash != "":
		DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var uniq := {}
	for st: Dictionary in sites:
		uniq[key_of(st)] = st
	keys = uniq.keys()
	# Copy on dispatch: the tasks read their own copy of each site, never the site plan's Dictionaries, which the
	# main thread keeps using (and may write) while the prefabs grow.
	_specs = []
	for st: Dictionary in uniq.values():
		_specs.append(st.duplicate(true))
	built.resize(keys.size())
	_grp = WorkerThreadPool.add_group_task(_grow, keys.size(), -1, true, "voxel craft")


func _grow(i: int) -> void:
	var st: Dictionary = _specs[i]
	var t0 := Time.get_ticks_msec()
	# RegionSites.prefab grows one part through a job of its own and sets _specs, not keys: the key from the part then.
	var pf: Dictionary = _pf_lookup(String(keys[i]) if i < keys.size() else key_of(st))
	if st.has("variant") and not pf.is_empty() and not bool(pf.get("far_tried", false)):
		pf = {}                               # kept by one who draws it singly, without the far mesh a town asks for
	if not pf.is_empty():
		_hits_mutex.lock()
		pf_hits += 1
		_hits_mutex.unlock()
	elif String(st["kind"]) == "structure" and String(st["type"]) not in Craft.PEN_STRUCTURES:
		var kind := String(st["type"])
		var sd := int(st["seed"])
		var tag := style_tag(st)
		var ctx: Dictionary = st.get("style", {}) if tag != "" else {}
		var htag := _Dwellers.tag(st)             # a named house's dwellers ("" for every other)
		if htag != "":
			ctx = ctx.duplicate()
			ctx["home"] = st["home"]
		var rtag := RoomsSwitch.tag(st)           # the journey's rooms ("" for the first ones)
		if rtag != "":
			ctx = ctx.duplicate()
			ctx["rooms"] = int(st.get("rooms", 0))
			ctx["fine"] = int(st.get("fine", 0))
			ctx["use"] = String(st.get("use", "home"))
		var path := _cache_path(kind, sd, tag + htag + rtag)
		var g := _cache_read(path, kind, ctx) if path != "" and not _Shipped.baking() else {}
		var ship_id := "%s|%d%s%s" % [kind, sd, htag, rtag]
		if g.is_empty() and path != "" and tag == "":
			# P1 perf: the copy shipped in the package for the default world (keyed by content, not scripts).
			var shipped := _Shipped.find("craft", ship_id)
			if shipped != "":
				g = _cache_read(shipped, kind)
		if g.is_empty():
			g = craft.grow_structure(kind, sd, ctx)
			if path != "":
				_cache_write(path, g)
				if tag == "":
					_Shipped.bake_copy("craft", ship_id, path)
		else:
			_hits_mutex.lock()
			cache_hits += 1
			_hits_mutex.unlock()
		pf = craft.finish_structure(g)
		if st.has("variant"):                 # a town's house or wall, drawn as instances (RegionSites._instance_layer)
			var coarse := craft.coarse_arrays(g, halved(g, ctx))
			if not coarse.is_empty():
				pf["coarse"] = coarse
			pf["far_tried"] = true
	elif _DressProps.has(String(st["type"])):      # a place's own small pieces, where one stands by itself and not in a town's dressing (net poles on a quay)
		pf = _DressProps.build(craft, String(st["type"]), int(st["seed"]))
	else:
		pf = craft.build_prop(String(st["type"]), int(st["seed"]), int(st.get("rooms", 0)))
	pf["grow_ms"] = Time.get_ticks_msec() - t0
	built[i] = pf
	_hits_mutex.lock()
	_ready.append(i)
	_hits_mutex.unlock()


## P1 perf: the indices of built[] that finished since the last call (the overworld reads their meshes back while
## the main thread would otherwise wait on the terrain's workers). A worker never touches a prefab after this.
func take_ready() -> Array[int]:
	_hits_mutex.lock()
	var out := _ready
	_ready = []
	_hits_mutex.unlock()
	return out


func wait() -> void:
	if _grp >= 0:
		if _specs.any(func(st: Dictionary) -> bool: return st.has("variant")):
			serve_growth(_grp, true)
		LoadTrace.wait_group(_grp)
		_grp = -1
		if pf_hits < keys.size():
			prune()


## Main thread: until a growth (a task, or a group of them) is done, answers what it asks of the renderer. A variant's coarse
## mesh is read back on its worker (VoxelCraft.coarse_arrays), and the renderer answers only on this thread: a caller that
## simply blocked waited for ever (the doors suite; a pager freed while a town was still growing).
static func serve_growth(task: int, group: bool) -> void:
	while not (WorkerThreadPool.is_group_task_completed(task) if group else WorkerThreadPool.is_task_completed(task)):
		RenderingServer.force_sync()
		OS.delay_usec(500)


## wait() for an owner being freed (maybe at shutdown, when LoadTrace's static vars may already be gone).
func wait_quiet() -> void:
	if _grp >= 0:
		serve_growth(_grp, true)
		WorkerThreadPool.wait_for_group_task_completion(_grp)
		_grp = -1


## Last resort for a job dropped before wait(): its owner must wait (ValleyLandscapeBuilder does, in its own
## PREDELETE). Here the tasks not yet started find no instance and do nothing, but those already inside _grow are
## running on this object: wait for them before its memory goes, and reclaim the pool's group.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _pf_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_pf_task)
		_pf_task = -1
	if what == NOTIFICATION_PREDELETE and _grp >= 0:
		push_warning("VoxelCraftJob freed before wait(): waiting for its worker tasks")
		# Not LoadTrace.wait_group: this may run at shutdown, after LoadTrace's static vars are gone.
		serve_growth(_grp, true)
		WorkerThreadPool.wait_for_group_task_completion(_grp)
		_grp = -1


# ------------------------------------------------------------------ finished prefab cache
# P1 perf (round five): a prefab as the overworld uses it, its mesh surfaces already read back (VoxelOverworld reads
# each built prefab's ArrayMesh from the GPU, about 1 s on the main thread), its collision faces, size, lights, hooks,
# flames, chimney top and wheel. user://cache/craftpf_<key>.bin, the key a hash of the same sources as the volume
# cache (_src_hash), the native voxel library's size and date, PF_VERSION and the prefab's kind, type and seed.
# Props are kept too (their builders run up to 2 s). A hit skips the grammar, the mesh and the read-back. Written
# after the overworld has read a miss back. Not shipped: the default world's 130 prefabs come to 74 MB.

const PF_MAGIC := 0x43504631             # "CPF1"
const PF_VERSION := 3                    # 2: prefabs through the merged mesher (round ten); 3: hashed, with a variant's far mesh
const PF_HEAD := 20                      # bytes before the packed buffers: magic, version, size (8), hash
const PF_MOST_BYTES := 1 << 28           # no house unpacks to more
const PF_PREFIX := "craftpf_"
const PF_SLOTS: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV,
	Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]
const PF_META_SKIP: Array[String] = ["mesh", "vol", "hung", "surfaces", "col", "grow_ms", "pf_cached", "coarse"]
const NATIVE_LIBS: Array[String] = ["realm_voxel.windows.template_debug.x86_64.dll",
	"realm_voxel.windows.template_release.x86_64.dll", "librealm_voxel.linux.template_debug.x86_64.so",
	"librealm_voxel.linux.template_release.x86_64.so"]
static var _native := ""
static var _used_files := {}              # path -> true: read or written by this process (prune)
static var _used_lock := Mutex.new()
static var _native_lock := Mutex.new()    # every craft worker asks for it, the first ones at once


## The native voxel library's files (size and date), where they are found: a change to the mesher's C++ misses.
static func _native_stamp() -> String:
	_native_lock.lock()
	var s := _native_locked()
	_native_lock.unlock()
	return s


static func _native_locked() -> String:
	if _native != "":
		return _native
	var parts: Array[String] = []
	for d: String in ["res://bin", OS.get_executable_path().get_base_dir()]:
		for n: String in NATIVE_LIBS:
			var p := d.path_join(n)
			if FileAccess.file_exists(p):
				var f := FileAccess.open(p, FileAccess.READ)
				parts.append("%s:%d:%d" % [n, f.get_length() if is_instance_valid(f) else -1, FileAccess.get_modified_time(p)])
	_native = "|".join(parts) if not parts.is_empty() else "none"
	return _native


func _pf_path(key: String) -> String:
	if _src_hash == "":
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("%s|pf v%d%s|%s|%s" % [_src_hash, PF_VERSION, "m" if Craft.merged_on() else "", _native_stamp(), key]).to_utf8_buffer())
	return "%s/%s%s.bin" % [CACHE_DIR, PF_PREFIX, ctx.finish().hex_encode().substr(0, 24)]


## The finished prefab from the user cache, else {} (worker).
func _pf_lookup(key: String) -> Dictionary:
	var path := _pf_path(key)
	if path == "" or _Shipped.baking():
		return {}
	var pf := pf_read(path)
	if not pf.is_empty():
		pf["pf_cached"] = true
		_note_use(path, true)
	return pf


## True when the finished prefab is on disk. It counts as used by this journey, so that prune leaves it.
func pf_known(key: String) -> bool:
	var path := _pf_path(key)
	if path == "" or not FileAccess.file_exists(path):
		return false
	_note_use(path, true)
	return true


## Any worker: a grown prefab with its surfaces read back, kept on disk (RegionSites.store_finished).
func pf_store(key: String, pf: Dictionary, surfs: Array, coarse: Array) -> void:
	if _src_hash != "" and not _Shipped.baking():
		_pf_write(_pf_path(key), key, pf, surfs, coarse)


## Writes, on a worker, the prefabs the overworld has just read back: [[index, surfaces], ...]. wait_pf_writes()
## before the job is dropped.
func write_pf_caches(items: Array) -> void:
	if _src_hash == "" or items.is_empty():
		return
	var jobs: Array = []
	for it: Array in items:
		var i: int = it[0]
		var pf: Dictionary = built[i]
		if pf.is_empty() or bool(pf.get("pf_cached", false)):
			continue
		jobs.append([_pf_path(String(keys[i])), String(keys[i]), pf, it[1]])
	if jobs.is_empty():
		return
	_pf_task = WorkerThreadPool.add_task(func() -> void:
		for jb: Array in jobs:
			_pf_write(String(jb[0]), String(jb[1]), jb[2] as Dictionary, jb[3] as Array), true, "craft prefab cache write")


func wait_pf_writes() -> void:
	if _pf_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_pf_task)
		_pf_task = -1


var _pf_task := -1


## {} on a miss or a file that is not whole: cut short, damaged or of another version. The buffers' hash is checked before
## anything is unpacked, so a bad file is grown anew without a word from the engine.
static func pf_read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	if not is_instance_valid(f) or f.get_length() < PF_HEAD or f.get_32() != PF_MAGIC or f.get_32() != PF_VERSION:
		return {}
	var size := f.get_64()
	var sum := f.get_32()
	var packed := f.get_buffer(f.get_length() - PF_HEAD)
	f.close()
	if size <= 0 or size > PF_MOST_BYTES or hash(packed) != sum:
		return {}
	var b := packed.decompress(size, FileAccess.COMPRESSION_ZSTD)
	if b.size() != size:
		return {}
	var r := StreamPeerBuffer.new()
	r.data_array = b
	var meta_v: Variant = JSON.parse_string(r.get_utf8_string(r.get_u32()))
	if not (meta_v is Dictionary):
		return {}
	var pf: Dictionary = _pf_decode(meta_v)
	pf["col"] = _pf_take(r, b).to_vector3_array()
	var surfs: Array = []
	var coarse: Array = [null, null]
	for s in r.get_u32():
		var what := r.get_u8()
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		for slot: int in PF_SLOTS:
			var tag := r.get_u8()
			if tag == 3: a[slot] = _pf_take(r, b).to_vector3_array()
			elif tag == 2: a[slot] = _pf_take(r, b).to_vector2_array()
			elif tag == 4: a[slot] = _pf_take(r, b).to_color_array()
			elif tag == 5: a[slot] = _pf_take(r, b).to_int32_array()
		if (what & 2) != 0:
			coarse[what & 1] = a
		else:
			surfs.append([a, (what & 1) == 1])
	pf["surfaces"] = surfs
	if typeof(coarse[0]) != TYPE_NIL or typeof(coarse[1]) != TYPE_NIL:
		pf["coarse"] = coarse
	return pf


static func _pf_take(r: StreamPeerBuffer, b: PackedByteArray) -> PackedByteArray:
	var n := r.get_u32()
	var at := r.get_position()
	r.seek(at + n)
	return b.slice(at, at + n)


static func _pf_put(w: StreamPeerBuffer, a: Array, what: int) -> void:
	w.put_u8(what)
	for slot: int in PF_SLOTS:
		var v: Variant = a[slot] if slot < a.size() else null
		var tag := 0
		var which: int = typeof(v)
		if which == TYPE_PACKED_VECTOR3_ARRAY: tag = 3
		elif which == TYPE_PACKED_VECTOR2_ARRAY: tag = 2
		elif which == TYPE_PACKED_COLOR_ARRAY: tag = 4
		elif which == TYPE_PACKED_INT32_ARRAY: tag = 5
		w.put_u8(tag)
		if tag != 0:
			var b: PackedByteArray = v.to_byte_array()
			w.put_u32(b.size())
			w.put_data(b)


## Beside the final name and renamed (two processes cannot tear it). `coarse`: a variant's far mesh, [[arrays, glow], ...].
static func _pf_write(path: String, _key: String, pf: Dictionary, surfs: Array, coarse: Array = []) -> void:
	var meta := {}
	for k: String in pf:
		if k not in PF_META_SKIP:
			meta[k] = pf[k]
	if path == "" or not _pf_supported(meta):
		return                        # a type this format does not keep: the prefab stays uncached
	var w := StreamPeerBuffer.new()
	var head := JSON.stringify(_pf_encode(meta), "", true, true).to_utf8_buffer()
	w.put_u32(head.size())
	w.put_data(head)
	var cb: PackedByteArray = (pf.get("col", PackedVector3Array()) as PackedVector3Array).to_byte_array()
	w.put_u32(cb.size())
	w.put_data(cb)
	w.put_u32(surfs.size() + coarse.size())
	for sf: Array in surfs:
		_pf_put(w, sf[0] as Array, 1 if bool(sf[1]) else 0)
	for cf: Array in coarse:
		_pf_put(w, cf[0] as Array, 3 if bool(cf[1]) else 2)
	var b := w.data_array
	var packed := b.compress(FileAccess.COMPRESSION_ZSTD)
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var tmp := "%s.%d.%d.tmp" % [path, OS.get_process_id(), OS.get_thread_caller_id()]
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not is_instance_valid(f):
		return
	f.store_32(PF_MAGIC)
	f.store_32(PF_VERSION)
	f.store_64(b.size())
	f.store_32(hash(packed))
	f.store_buffer(packed)
	var whole := f.get_error() == OK      # a full disk
	f.close()
	var dir := DirAccess.open(CACHE_DIR)
	if not is_instance_valid(dir):
		return
	if not whole or dir.rename(tmp.get_file(), path.get_file()) != OK:
		dir.remove(tmp.get_file())
		return
	_note_use(path, false)


## A digest of a prefab as the game uses it, the same whichever path made it: grown fresh, read from the volume
## cache (both hold an ArrayMesh) or read finished from the prefab cache (surfaces arrays, no mesh). It covers the
## collision faces, the metadata (key order ignored: the cache writes it sorted) and every surface's glow flag and
## PF_SLOTS arrays. Slots outside PF_SLOTS (the mesher's tangents) are not kept by the cache and not read by the
## voxel shader or the chunk merge (VoxelMeshKit.Batch.add_arrays), so they are left out
## (tests/world/test_craft_cache_roundtrip.gd guards both). `deep` false: each surface's vertex and index counts
## only, without reading a mesh back (much cheaper; for tests that sign many rounds, like the valley load stress).
static func prefab_digest(pf: Dictionary, deep := true) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var col: PackedVector3Array = pf.get("col", PackedVector3Array())
	ctx.update(("col %d\n" % col.size()).to_utf8_buffer())
	ctx.update(col.to_byte_array())
	var meta := {}
	for k: Variant in pf:
		if String(k) not in PF_META_SKIP:
			meta[String(k)] = pf[k]
	ctx.update(("meta %s\n" % var_to_str(_canon(meta))).to_utf8_buffer())
	if not deep:
		var msh: ArrayMesh = pf.get("mesh")
		if not pf.has("surfaces") and msh != null:
			for si in msh.get_surface_count():
				ctx.update(("surface glow=%s v=%d i=%d\n" % [msh.surface_get_name(si) == "glow",
					msh.surface_get_array_len(si), msh.surface_get_array_index_len(si)]).to_utf8_buffer())
		else:
			for sf: Array in pf.get("surfaces", []):
				var a: Array = sf[0]
				var av: Variant = a[Mesh.ARRAY_VERTEX]
				var ai: Variant = a[Mesh.ARRAY_INDEX]
				ctx.update(("surface glow=%s v=%d i=%d\n" % [bool(sf[1]), (av as PackedVector3Array).size() if av != null
					else 0, (ai as PackedInt32Array).size() if ai != null else 0]).to_utf8_buffer())
		return ctx.finish().hex_encode()
	for sf: Array in prefab_surfaces(pf):
		var a: Array = sf[0]
		ctx.update(("surface glow=%s\n" % bool(sf[1])).to_utf8_buffer())
		for slot: int in PF_SLOTS:
			var v: Variant = a[slot] if slot < a.size() else null
			ctx.update(("slot %d %s\n" % [slot, type_string(typeof(v))]).to_utf8_buffer())
			if v != null:
				ctx.update(v.to_byte_array())
	return ctx.finish().hex_encode()


## A prefab's surfaces as [[arrays, glow], ...]: its prefab-cache surfaces, else read from its mesh (main thread).
static func prefab_surfaces(pf: Dictionary) -> Array:
	if pf.has("surfaces"):
		return pf["surfaces"]
	var out: Array = []
	var msh: ArrayMesh = pf.get("mesh")
	if msh != null:
		for si in msh.get_surface_count():
			out.append([msh.surface_get_arrays(si), msh.surface_get_name(si) == "glow"])
	return out


## Dictionaries with their keys in sorted order, recursively (for digests that must not see key order).
static func _canon(v: Variant) -> Variant:
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _canon(x))
	if not (v is Dictionary):
		return v
	var ks: Array = (v as Dictionary).keys()
	ks.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var o := {}
	for k: Variant in ks:
		o[String(k)] = _canon(v[k])
	return o


## Packed arrays are kept as their bytes: what throws a finely worked room's shadows, and the wares of its shop.
const PF_PACKED: Array[int] = [TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_INT32_ARRAY]


static func _pf_supported(v: Variant) -> bool:
	var which: int = typeof(v)
	if which in PF_PACKED or which == TYPE_AABB:
		return true
	if which == TYPE_NIL or which == TYPE_BOOL or which == TYPE_INT or which == TYPE_FLOAT or which == TYPE_STRING or which == TYPE_STRING_NAME or which == TYPE_VECTOR3 or which == TYPE_VECTOR3I or which == TYPE_VECTOR2 or which == TYPE_COLOR:
		return true
	elif which == TYPE_ARRAY:
		for x: Variant in v:
			if not _pf_supported(x):
				return false
		return true
	elif which == TYPE_DICTIONARY:
		for k: Variant in v:
			if not (k is String) or not _pf_supported(v[k]):
				return false
		return true
	return false


## JSON with tags for the types a prefab's metadata holds (ints, non-finite floats, vectors, colours).
static func _pf_encode(v: Variant) -> Variant:
	var which: int = typeof(v)
	if which == TYPE_INT: return {"_i": v}
	elif which == TYPE_FLOAT: return v if is_finite(v) else {"_f": "inf" if float(v) > 0.0 else ("-inf" if float(v) < 0.0 else "nan")}
	elif which == TYPE_VECTOR3: return {"_v3": [_pf_encode(v.x), _pf_encode(v.y), _pf_encode(v.z)]}
	elif which == TYPE_VECTOR3I: return {"_v3i": [v.x, v.y, v.z]}
	elif which == TYPE_VECTOR2: return {"_v2": [_pf_encode(v.x), _pf_encode(v.y)]}
	elif which == TYPE_COLOR: return {"_c": [v.r, v.g, v.b, v.a]}
	elif which == TYPE_AABB: return {"_bb": [_pf_encode(v.position), _pf_encode(v.size)]}
	elif which in PF_PACKED: return {"_p": [which, Marshalls.raw_to_base64(v.to_byte_array())]}
	elif which == TYPE_ARRAY:
		return (v as Array).map(func(x: Variant) -> Variant: return _pf_encode(x))
	elif which == TYPE_DICTIONARY:
		var o := {}
		for k: Variant in v:
			o[String(k)] = _pf_encode(v[k])
		return o
	return v


static func _pf_decode(v: Variant) -> Variant:
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _pf_decode(x))
	if not (v is Dictionary):
		return v
	var d: Dictionary = v
	if d.size() == 1:
		if d.has("_i"):
			return int(d["_i"])
		if d.has("_f"):
			return INF if str(d["_f"]) == "inf" else (-INF if str(d["_f"]) == "-inf" else NAN)
		if d.has("_v3"):
			return Vector3(float(_pf_decode(d["_v3"][0])), float(_pf_decode(d["_v3"][1])), float(_pf_decode(d["_v3"][2])))
		if d.has("_v3i"):
			return Vector3i(int(d["_v3i"][0]), int(d["_v3i"][1]), int(d["_v3i"][2]))
		if d.has("_v2"):
			return Vector2(float(_pf_decode(d["_v2"][0])), float(_pf_decode(d["_v2"][1])))
		if d.has("_bb"):
			return AABB(_pf_decode(d["_bb"][0]), _pf_decode(d["_bb"][1]))
		if d.has("_p"):
			var raw := Marshalls.base64_to_raw(String(d["_p"][1]))
			var which: int = int(d["_p"][0])
			if which == TYPE_PACKED_VECTOR3_ARRAY:
				return raw.to_vector3_array()
			elif which == TYPE_PACKED_VECTOR2_ARRAY:
				return raw.to_vector2_array()
			elif which == TYPE_PACKED_COLOR_ARRAY:
				return raw.to_color_array()
			return raw.to_int32_array()
		if d.has("_c"):
			return Color(float(d["_c"][0]), float(d["_c"][1]), float(d["_c"][2]), float(d["_c"][3]))
	var o := {}
	for k: Variant in d:
		o[k] = _pf_decode(d[k])
	return o


# ------------------------------------------------------------------ cache

## "" when the cache cannot be trusted: sources not readable (an export without them) or REALM_NO_FIELD_CACHE set.
static func _sources_hash() -> String:
	if OS.get_environment("REALM_NO_FIELD_CACHE") != "":
		return ""
	# The scripts do not change while the game runs, and other data has another key: read once, whoever else asks waits for it.
	var of := "%s|%s|%d" % [DataRoot.dir(), DataPacks.content_key(), DataRoot.shared_version]
	_sources_lock.lock()
	if _sources_of != of:
		_sources_said = _read_sources()
		_sources_of = of
	var said := _sources_said
	_sources_lock.unlock()
	return said


static var _sources_lock := Mutex.new()
static var _sources_of := "-"           # op_lint: static ok, under _sources_lock
static var _sources_said := ""          # op_lint: static ok, under _sources_lock


static func _read_sources() -> String:
	var files: Array[String] = []
	_collect("res://world", ".gd", files)
	if files.size() < 20:
		# b-load: an exported build keeps its scripts as compiled tokens (.gdc), whose bytes change exactly when the
		# scripts do; without this the export never used the cache and every load grew every building.
		_collect("res://world", ".gdc", files)
	if files.size() < 20:
		return ""
	var data := DataRoot.dir()
	for sub: String in ["biomes", "cultures", "structures"]:
		_collect(data.path_join(sub), ".json", files)
	files.append(data.path_join(preload("res://themes/theme_data.gd").resolve_rel(HouseFill.TABLE)))      # what stands in the peoples' houses is grown from it
	files.sort()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("engine %s\n" % str(Engine.get_version_info().get("string", ""))).to_utf8_buffer())
	# A data pack or a non-default theme changes what is read here, so the one key function for design data,
	# ShippedCache.data_key(), joins the key then (docs/prod/packs/README.md "Caches"). As shipped the key is
	# what it was.
	if DataPacks.content_key() != "":
		ctx.update(("packs %s\n" % _Shipped.data_key()).to_utf8_buffer())
		for sub: String in ["res://themes"]:            # a theme's buildings are raised by the scripts there too
			var th: Array[String] = []
			_collect(sub, ".gd", th)
			if th.is_empty():
				_collect(sub, ".gdc", th)
			th.sort()
			for f0: String in th:
				if not f0.contains("/tests/") and not f0.contains("/tools/"):
					ctx.update(FileAccess.get_file_as_bytes(f0))
	for f: String in files:
		if f.ends_with(".gdc"):
			var raw := FileAccess.get_file_as_bytes(f)
			if raw.size() < 16:
				return ""
			ctx.update(("%s\n" % f.get_file()).to_utf8_buffer())
			ctx.update(raw)
			continue
		var txt := FileAccess.get_file_as_string(f)
		if f.ends_with(".gd") and txt.length() < 16:
			return ""
		ctx.update(("%s\n" % f.get_file()).to_utf8_buffer())
		ctx.update(txt.to_utf8_buffer())
	return ctx.finish().hex_encode()


static func _collect(dir_path: String, ext: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if not is_instance_valid(d):
		return
	for f: String in d.get_files():
		if f.ends_with(ext):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		if not sub.begins_with("."):
			_collect(dir_path.path_join(sub), ext, out)


func _cache_path(kind: String, sd: int, tag := "") -> String:
	if _src_hash == "":
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("%s|%s|%d%s" % [_src_hash, kind, sd, tag]).to_utf8_buffer())
	return "%s/%s%s.bin" % [CACHE_DIR, CACHE_PREFIX, ctx.finish().hex_encode().substr(0, 24)]


## {} on a miss or a file that does not read back whole. The palette is not stored: it is put back from the same
## source the grammar used (the cottage kit, or the M4 biome profile bound to a fresh volume).
func _cache_read(path: String, kind: String, style := {}) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if not is_instance_valid(f) or f.get_32() != CACHE_MAGIC:
		return {}
	var size := Vector3i(int(f.get_32()), int(f.get_32()), int(f.get_32()))
	var meta_v: Variant = JSON.parse_string(f.get_pascal_string())
	var n := int(f.get_32())
	var data := f.get_buffer(n)
	if not (meta_v is Dictionary) or data.size() != n or n != size.x * size.y * size.z or f.get_32() != CACHE_MAGIC:
		return {}
	var meta: Dictionary = meta_v
	var vol := VoxelVolume.new()
	vol.create(size)
	_bind_palette(vol, meta, style)
	vol.set_data(data)
	_note_use(path, path.begins_with("user://"))
	return {"vol": vol, "meta": meta}


static func _bind_palette(vol: VoxelVolume, meta: Dictionary, style: Dictionary) -> void:
	if meta.get("pal") is Array:
		# An M5 to M12 builder's own bound palette, kept with its volume.
		var i := 1
		for e: Array in meta["pal"]:
			vol.set_palette_entry(i, Color(float(e[0]), float(e[1]), float(e[2])), float(e[3]), bool(e[4]))
			vol.set_palette_surface(i, int(e[5]))
			i += 1
	elif int(meta.get("m", 0)) == 1:
		var prof := M4BiomeData.profile(StringName(String(style.get("biome", "temperate_meadow"))),
				StringName(String(style.get("culture", "hearthfolk"))), "")
		M4BiomeData.bind_palette_to_volume(vol, prof)
	else:
		VoxelPalette.new(&"cottage").apply_to(vol)


## A grown volume in voxels twice the size, for VoxelCraft.coarse_arrays: a coarse voxel stands where at least three of
## its eight do (a wall or a board one voxel thick stays, a single post goes), in the colour most of them carry, the
## upper of two as common. About 0.1 s a house on a worker, once. Null when the volume's palette is not known.
static func halved(g: Dictionary, style: Dictionary) -> VoxelVolume:
	var vol: VoxelVolume = g["vol"]
	var meta: Dictionary = g["meta"]
	if bool(meta.get("m5", false)) and not vol.has_meta(&"m4_palette") and not meta.has("pal"):
		return null
	var sz := vol.get_size()
	var hs := (sz + Vector3i.ONE) / 2
	var src := vol.get_data()
	var even := Vector3i(hs.x * 2, hs.y * 2, hs.z * 2)
	if even != sz:                             # one more empty layer where a side is odd, so every cell has its eight
		var pad := PackedByteArray()
		pad.resize(even.x * even.y * even.z)
		for y in sz.y:
			for z in sz.z:
				var o := sz.x * (z + sz.z * y)
				var d := even.x * (z + even.z * y)
				for x in sz.x:
					pad[d + x] = src[o + x]
		src = pad
	var out := PackedByteArray()
	out.resize(hs.x * hs.y * hs.z)
	var row := even.x
	var lay := even.x * even.z
	var i := 0
	for y in hs.y:
		for z in hs.z:
			var b := (y * 2) * lay + (z * 2) * row
			for x in hs.x:
				# The four 2-voxel runs of the cell, the upper ones first: most cells are empty or all one voxel.
				var a0 := src.decode_u16(b + lay)
				var a1 := src.decode_u16(b + lay + row)
				var a2 := src.decode_u16(b)
				var a3 := src.decode_u16(b + row)
				b += 2
				if (a0 | a1 | a2 | a3) != 0:
					if a0 == a1 and a0 == a2 and a0 == a3 and (a0 & 255) == (a0 >> 8):
						out[i] = a0 & 255
					else:
						var ids := [a0 >> 8, a0 & 255, a1 >> 8, a1 & 255, a2 >> 8, a2 & 255, a3 >> 8, a3 & 255]
						var solid := 8 - ids.count(0)
						if solid >= 3:
							var best := 0
							var best_n := 0
							for id: int in ids:
								if id != 0 and id != best:
									var c := ids.count(id)
									if c > best_n:
										best_n = c
										best = id
							out[i] = best
				i += 1
	var half := VoxelVolume.new()
	half.create(hs)
	if vol.has_meta(&"m4_palette"):            # the M4 and later builders leave the palette they bound on the volume
		(vol.get_meta(&"m4_palette") as VoxelPalette).apply_to(half)
	else:
		_bind_palette(half, meta, style)
	half.set_data(out)
	return half


## Written beside the final name and renamed, so two processes growing the same prefab cannot tear the file.
func _cache_write(path: String, g: Dictionary) -> void:
	var meta: Dictionary = g["meta"]
	var vol: VoxelVolume = g["vol"]
	if bool(meta.get("m5", false)):
		# M5 to M12 builders bind their own palettes: kept with the volume (a town has forty such buildings, 4 to 10 s each).
		var own: VoxelPalette = vol.get_meta(&"m4_palette", null) as VoxelPalette
		if not is_instance_valid(own):
			return
		var rows: Array = []
		var ents: Array = own.get("_entries")
		for i in range(1, ents.size()):
			var c: Color = ents[i][0]
			rows.append([c.r, c.g, c.b, float(ents[i][1]), bool(ents[i][2]), int(ents[i][3])])
		meta = meta.duplicate()
		meta["pal"] = rows
	var tmp := "%s.%d.%d.tmp" % [path, OS.get_process_id(), OS.get_thread_caller_id()]
	var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if not is_instance_valid(f):
		return
	var size := vol.get_size()
	var data := vol.get_data()
	f.store_32(CACHE_MAGIC)
	f.store_32(size.x)
	f.store_32(size.y)
	f.store_32(size.z)
	f.store_pascal_string(JSON.stringify(meta, "", true, true))
	f.store_32(data.size())
	f.store_buffer(data)
	f.store_32(CACHE_MAGIC)
	f.close()
	var dir := DirAccess.open(CACHE_DIR)
	if not is_instance_valid(dir):
		return
	if dir.rename(tmp.get_file(), path.get_file()) != OK:
		dir.remove(tmp.get_file())


## Any thread. The grown houses on disk are held to a size, not a number: those unused the longest go first, and never one
## this process has read or written (a journey keeps its own). Half-written files older than a day go too.
static func prune(keep_bytes := CACHE_KEEP_BYTES, at_dir := CACHE_DIR) -> int:
	var dir := DirAccess.open(at_dir)
	if not is_instance_valid(dir):
		return 0
	_used_lock.lock()
	var mine := _used_files.duplicate()
	_used_lock.unlock()
	var olds: Array = []
	var sum := 0
	var stale := Time.get_unix_time_from_system() - USED_EVERY_S
	for fname in dir.get_files():
		if not (fname.begins_with(CACHE_PREFIX) or fname.begins_with(PF_PREFIX)):
			continue
		var path := at_dir + "/" + fname
		var at := FileAccess.get_modified_time(path)
		if fname.ends_with(".tmp"):
			if at < stale:
				dir.remove(fname)
		elif fname.ends_with(".bin"):
			var n := FileAccess.get_size(path)
			sum += n
			if not mine.has(path):
				olds.append([at, fname, n])
	olds.sort()
	var gone := 0
	for o: Array in olds:
		if sum <= keep_bytes:
			break
		if dir.remove(String(o[1])) == OK:
			sum -= int(o[2])
			gone += 1
	return gone


## A file this journey uses. Its date is its last use, set again at most once a day (its first four bytes written over
## with themselves).
static func _note_use(path: String, touch: bool) -> void:
	_used_lock.lock()
	var known := _used_files.has(path)
	_used_files[path] = true
	_used_lock.unlock()
	if known or not touch or Time.get_unix_time_from_system() - FileAccess.get_modified_time(path) < USED_EVERY_S:
		return
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	if is_instance_valid(f):
		var first := f.get_buffer(4)
		f.seek(0)
		f.store_buffer(first)
