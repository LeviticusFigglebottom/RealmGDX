extends SceneTree
## Nothing that can appear suddenly in play may be drawn for the first time in play (scenes/valley/first_looks.gd).
##   FL1  every file that draws (a spatial shader, a script that puts a drawn node) is accounted for: on the list, or named below
##   FL2  every entry of the list really gives at least one sample, and a second round gives none twice
##   FL3  nothing below is named that is on the list, or is no longer there
## Headless builds no pipelines: whether none is built in play is told in a window (tools/perf/play_session.gd names=1, PIPES IN ALL).
## Planted: plant=unlisted (a drawing file nobody knows: FL1 red), plant=empty (an entry that gives nothing: FL2 red)
##   godot --headless --path game --script res://tests/perf/test_first_looks.gd

const LOOKS := "res://scenes/valley/first_looks.gd"
const ACCOUNT := "res://tests/perf/first_looks_account.json"
const SKIP := ["/tests/", "/tools/", "/addons/", "/.godot/"]
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _say(id: String, ok: bool, what: String) -> void:
	print("%s %s: %s" % ["PASS" if ok else "FAIL", id, what])
	_bad += int(not ok)


func _drawers(dir: String, out: PackedStringArray, puts: RegEx, spatial: RegEx) -> void:
	for f: String in DirAccess.get_files_at(dir):
		var p := dir.path_join(f)
		if f.ends_with(".gd") and p != LOOKS and puts.search(FileAccess.get_file_as_string(p)) != null:
			out.append(p)
		elif f.ends_with(".gdshader") and spatial.search(FileAccess.get_file_as_string(p)) != null:
			out.append(p)
	for d: String in DirAccess.get_directories_at(dir):
		if not SKIP.any(func(s: String) -> bool: return (dir.path_join(d) + "/").contains(s)):
			_drawers(dir.path_join(d), out, puts, spatial)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var fl := load(LOOKS) as GDScript
	var kinds: Dictionary = fl.get_script_constant_map()["KINDS"]
	var listed := {}
	for k: String in kinds:
		for f: String in kinds[k]:
			listed[f] = k
	var account: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ACCOUNT))
	var named := {}
	for group: String in ["not_sudden", "not_judged_first_hours", "not_judged_yet"]:
		for f: String in account[group]:
			named[f] = group
	var puts := RegEx.create_from_string("(MeshInstance3D|MultiMeshInstance3D|GPUParticles3D|CPUParticles3D|Sprite3D|Label3D|Decal|ImmediateMesh|FogVolume)\\.new\\(\\)")
	var spatial := RegEx.create_from_string("shader_type\\s+(spatial|particles)")
	var found := PackedStringArray()
	_drawers("res://", found, puts, spatial)
	if args.has("plant=unlisted"):
		found.append("res://combat/vfx/a_new_effect.gd")
	var lost := []
	for f: String in found:
		if not listed.has(f) and not named.has(f):
			lost.append(f)
	_say("FL1", lost.is_empty(), "%d files draw: %d on the list, %d in the account; nobody knows of: %s" % [found.size(), Array(found).filter(func(f: String) -> bool: return listed.has(f)).size(), named.size(), lost])
	var stale := named.keys().filter(func(f: String) -> bool: return listed.has(f) or not found.has(f))
	var gone := listed.keys().filter(func(f: String) -> bool: return not FileAccess.file_exists(f))
	_say("FL3", stale.is_empty() and gone.is_empty(), "named without need %s, listed but not there %s; still to be judged: %d of the first two hours, %d later ones" % [stale, gone, (account["not_judged_first_hours"] as Array).size(), (account["not_judged_yet"] as Array).size()])
	var host := Node3D.new()
	root.add_child(host)
	var n: Node3D = fl.call("put", host)
	var empty := []
	var had := 0
	for k: String in kinds:
		if k in ["doll", "carpet"]:                    # they need the valley: told by the window run
			continue
		var before := (n.get(&"_kept") as Dictionary).size()
		var src: Node = n.call("_make_" + k)
		if src != null:
			if not args.has("plant=empty"):
				n.call("_keep", src, k)
			src.free()
		var made := (n.get(&"_kept") as Dictionary).size() - before
		print("  %s: %d samples" % [k, made])
		had += made
		if made == 0:
			empty.append(k)
	var twice: Node = n.call("_make_blood")
	n.call("_keep", twice, "blood")
	twice.free()
	var total := (n.get(&"_kept") as Dictionary).size()
	_say("FL2", empty.is_empty() and total == had, "%d samples stand, entries that gave none %s, a second round of blood added %d" % [had, empty, total - had])
	print("FIRST LOOKS %s" % ("OK" if _bad == 0 else "%d FAILED" % _bad))
	host.free()
	quit(1 if _bad > 0 else 0)
