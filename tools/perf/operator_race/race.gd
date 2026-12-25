extends Node
## The first run of a script operator by several threads at once (Godot a661dfdbc, gdscript_vm.cpp OPCODE_OPERATOR): the
## cache in the bytecode is written signature first, function last, and read without the lock. Each round loads a new script
## with `ops` operators of one kind and lets every core run it at the same moment.
##   <godot or an export template> --headless --path tools/perf/operator_race -- mode=untyped [rounds=200] [ops=2000]
## Exit 139 (a jump to address 0) when it hits. Modes: see `shape`. A debug build never caches / and %, a release build does.
var _go := 0


func _ready() -> void:
	var mode := "untyped"
	var rounds := 200
	var ops := 2000
	for a: String in OS.get_cmdline_user_args():
		match a.get_slice("=", 0):
			"mode": mode = a.get_slice("=", 1)
			"rounds": rounds = a.get_slice("=", 1).to_int()
			"ops": ops = a.get_slice("=", 1).to_int()
	var n := OS.get_processor_count()
	var bad := 0
	for r in rounds:
		# [parameters, what each line does]
		var shape: Array = {
			"untyped": ["a, b", "s = a + b", "var s = 0"], "warm": ["a, b", "s = a + b", "var s = 0"],
			"typed": ["a: int, b: int", "s = a + b", "var s: int = 0"],
			"int_divide": ["a: int, b: int", "s = a / b", "var s: int = 0"], "int_modulo": ["a: int, b: int", "s = a % b", "var s: int = 0"],
			"int_posmod": ["a: int, b: int", "s = posmod(a, b)", "var s: int = 0"],
			"float_divide": ["a: float, b: float", "s = a / b", "var s: float = 0.0"],
			"object_null": ["a: int, b: int, o: RefCounted = keep", "s = o == null", "var s: bool = false"],
			"object_not": ["a: int, b: int, o: RefCounted = keep", "s = not o", "var s: bool = false"],
			"object_if": ["a: int, b: int, o: RefCounted = keep", "if o: s += 1", "var s: int = 0"],
			"is_same": ["a: int, b: int, o: RefCounted = keep", "s = is_same(o, null)", "var s: bool = false"],
			"array_item": ["a: int, b: int, l: Array[int] = [1, 2]", "s = l[0] + l[1]", "var s: int = 0"],
			"dict_item": ["a: int, b: int, d: Dictionary = {1: 2}", "s = d[1] == 2", "var s: bool = false"],
			"compound": ["a: int, b: int, d: Dictionary = {1: 2}", "d[1] += 0", "var s: int = 0"],
			"for_untyped": ["a: int, b: int, l: Array = [1]", "for x in l: s += int(x)", "var s: int = 0"],
			"enum_match": ["a: int, b: int, v: Variant = 3", "match v:\n\t\t3: s += 1", "var s: int = 0"],
			"string_format": ["a: int, b: int", "s = \"%d\" % a", "var s: String = \"\""],
			"in_dict": ["a: int, b: int, d: Dictionary = {1: 2}", "s = a in d", "var s: bool = false"],
			"typed_dict": ["a: int, b: int, d: Dictionary[int, int] = {1: 2}", "s = d[1] == 2", "var s: bool = false"],
			"typed_dict_get": ["a: int, b: int, d: Dictionary[int, int] = {1: 2}", "s = d.get(1) == 2", "var s: bool = false"],
			"typed_back": ["a: int, b: int, l: Array[int] = [1]", "s = l.back() == 2", "var s: bool = false"],
			"max": ["a: int, b: int", "s = max(a, b) + 1", "var s: int = 0"], "maxi": ["a: int, b: int", "s = maxi(a, b) + 1", "var s: int = 0"],
			"weak_var": ["a: int, b: int", "s = w + a", "var s: int = 0\n\tvar w = 5"], "infer_var": ["a: int, b: int", "s = w + a", "var s: int = 0\n\tvar w := 5"],
			"mixed_ternary": ["a: int, b: int", "s = (a if b > 1 else 0.5) + 1.0", "var s: float = 0.0"],
			"cast": ["a: int, b: int, v: Variant = 3", "s = int(v) + a", "var s: int = 0"], "as_cast": ["a: int, b: int, v: Variant = 3", "s = (v as int) + a", "var s: int = 0"],
			"vector_part": ["a: int, b: int, p: Vector3 = Vector3.ONE", "s = p.x + p[1]", "var s: float = 0.0"],
			"const_dict": ["a: int, b: int", "s = D[1] == 2", "var s: bool = false"], "const_dict_dot": ["a: int, b: int", "s = D2.k == 2", "var s: bool = false"],
			"const_chain": ["a: int, b: int", "s = D2.lo.y + a", "var s: int = 0"], "const_chain_class": ["a: int, b: int", "s = K.D.lo.y + a", "var s: int = 0"],
			"in_list": ["a: int, b: int, v: Variant = 3", "s = v in [1, 2]", "var s: bool = false"], "typed_in_list": ["a: int, b: int", "s = a in [1, 2]", "var s: bool = false"],
			"weak_member": ["a: int, b: int", "s = weak + a", "var s: int = 0"], "typed_member": ["a: int, b: int", "s = strong + a", "var s: int = 0"],
			"untyped_return": ["a: int, b: int", "s = loose() + a", "var s: int = 0"], "typed_return": ["a: int, b: int", "s = tight() + a", "var s: int = 0"],
			"capture": ["a: int, b: int", "s += 1", "var s: int = 0\n\tvar f := func() -> int:\n\t\tvar s: int = 0\n\t\ts = a + b\n\t\ts = a - b\n\t\treturn s\n\tfor _k in 3: s += int(f.call())"],
			"not_variant": ["a: int, b: int, v: Variant = 3", "s = not v", "var s: bool = false"], "and_variant": ["a: int, b: int, v: Variant = 3", "s = v and b", "var s: bool = false"],
			"for_dict": ["a: int, b: int, d: Dictionary = {1: 2}", "for k in d: s += 1 if k == 1 else 0", "var s: int = 0"],
			"array_eq": ["a: int, b: int, l: Array = [1]", "s = l == l", "var s: bool = false"], "format_variant": ["a: int, b: int, v: Variant = 3", "s = \"%s\" % v", "var s: String = \"\""],
			"in_variant": ["a: int, b: int, v: Variant = 3, d: Dictionary = {1: 2}", "s = v in d", "var s: bool = false"],
			"minus_variant": ["a: int, b: int, v: Variant = 3", "s = -v", "var s: int = 0"], "string_eq_name": ["a: int, b: int, n: StringName = &\"x\"", "s = n == \"x\"", "var s: bool = false"],
			"packed_item": ["a: int, b: int, l: PackedInt32Array = PackedInt32Array([1, 2])", "s = l[0] + l[1]", "var s: int = 0"],
		}[mode]
		var src := PackedStringArray(["extends RefCounted", "const D := {1: 2}", "const D2 := {k = 2, lo = Vector3i(1, 2, 3)}", "class K:\n\tconst D := {lo = Vector3i(1, 2, 3)}", "var weak = 5", "var strong := 5", "var keep := RefCounted.new()",
			"func loose():\n\treturn 5", "func tight() -> int:\n\treturn 5", "func f(%s):" % shape[0], "\t" + shape[2]])
		for i in ops:
			src.append("\t" + shape[1])
		src.append("\treturn s")
		var sc := GDScript.new()
		sc.source_code = "\n".join(src) + "\n"
		if sc.reload() != OK:
			print("RACE does not parse")
			get_tree().quit(2)
			return
		var o: RefCounted = sc.new()
		if mode == "warm":
			o.call(&"f", 7, 3)
		_go = 0
		var threads: Array[Thread] = []
		for k in n:
			var t := Thread.new()
			t.start(_one.bind(o))
			threads.append(t)
		OS.delay_msec(2)
		_go = 1
		for t2 in threads:
			t2.wait_to_finish()
		if r % 20 == 0:
			print("RACE round %d" % r)
	print("RACE %s: %d rounds of %d operators on %d threads, no crash (%d)" % [mode, rounds, ops, n, bad])
	get_tree().quit(0)


func _one(o: RefCounted) -> Variant:
	while _go == 0:
		pass
	return o.call(&"f", 7, 3)
