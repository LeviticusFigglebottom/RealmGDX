class_name SkHooks
extends RefCounted
## Cloud SK: the base of one attribute's hook module (game/scenes/valley/sk/hooks/sk_hooks_<attribute>.gd). A module
## watches the valley's own signals and commands for its skills' uses (learning by doing) and calls `use(source,
## amount)`; it holds no state that must be saved (the book holds the XP). Bound again when a load swaps the book.
##
## Helpers: `on_command(op, fn)` for applied ValleySurfaces ops (fn(rec)); `on_sim(op, fn)` for SIM commands through
## the command bus after they ran (fn(cmd: GameCommand, result: Dictionary), result from the router).

var lv: Node = null
var book: SkillBook = null
var slot := 0
var _cmd_fns: Dictionary = {}      # op -> Array[Callable]
var _sim_fns: Dictionary = {}      # op -> Array[Callable]
var _surf_bound: Object = null
var _bus_bound: Object = null


func bind(p_lv: Node, p_book: SkillBook, p_slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	lv = p_lv
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd bind:21")
	book = p_book
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd bind:22")
	slot = p_slot
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd bind:23")
	_on_bind()


## Override: connect to signals here (called on every bind).
func _on_bind() -> void:
	var zzt := Time.get_ticks_usec()
	pass


## Drops every connection (a rebind makes new modules; old ones must not keep counting).
func unbind() -> void:
	var zzt := Time.get_ticks_usec()
	_on_unbind()
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd unbind:34")
	if _surf_bound != null and is_instance_valid(_surf_bound) and _surf_bound.is_connected(&"command_applied", _on_command_applied):
		_surf_bound.disconnect(&"command_applied", _on_command_applied)
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd unbind:36")
	if _bus_bound != null and _bus_bound.is_connected(&"dispatched", _on_dispatched):
		_bus_bound.disconnect(&"dispatched", _on_dispatched)
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd unbind:38")
	_surf_bound = null
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd unbind:39")
	_bus_bound = null
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd unbind:40")
	_cmd_fns.clear()
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd unbind:41")
	_sim_fns.clear()
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd unbind:42")
	book = null


## Override: disconnect what _on_bind connected.
func _on_unbind() -> void:
	var zzt := Time.get_ticks_usec()
	pass


## Override: polled every ValleySkillBookLife.TICK_S (0.25 s) of valley frames.
func tick(_lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as ValleySession if lv != null else null


## A named use (the skill file's `sources`); returns SkillBook.practise's result.
func use(source_id: String, amount: float = 1.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if book == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd use:63")
	return book.use(slot, source_id, amount)


func on_command(op: StringName, fn: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	if not _cmd_fns.has(op):
		_cmd_fns[op] = []
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd on_command:69")
	(_cmd_fns[op] as Array).append(fn)
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd on_command:70")
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd on_command:71")
	if s != null and s.surfaces != null and s.surfaces != _surf_bound:
		_surf_bound = s.surfaces
		s.surfaces.command_applied.connect(_on_command_applied)


func on_sim(op: StringName, fn: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	if not _sim_fns.has(op):
		_sim_fns[op] = []
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd on_sim:79")
	(_sim_fns[op] as Array).append(fn)
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd on_sim:80")
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd on_sim:81")
	var bus: Object = s.game_session.bus if s != null and s.game_session != null else null
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd on_sim:82")
	if bus != null and bus != _bus_bound:
		_bus_bound = bus
		bus.connect(&"dispatched", _on_dispatched)


func _on_command_applied(rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if int(rec.get("player_slot", -1)) != slot or not bool(rec.get("ok", true)):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd _on_command_applied:90")
	for fn: Callable in _cmd_fns.get(StringName(rec.get("op", &"")), []):
		if fn.is_valid():
			fn.call(rec)


func _on_dispatched(cmd: GameCommand) -> void:
	var zzt := Time.get_ticks_usec()
	if cmd == null or cmd.slot != slot:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd _on_dispatched:98")
	var fns: Array = _sim_fns.get(StringName(cmd.op), [])
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd _on_dispatched:99")
	if fns.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd _on_dispatched:101")
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd _on_dispatched:102")
	var res: Dictionary = s.sim_router.last_result(slot) if s != null and s.sim_router != null else {}
	zzt = LoadTrace.zz(zzt, "sk_hooks.gd _on_dispatched:103")
	for fn: Callable in fns:
		if fn.is_valid():
			fn.call(cmd, res)
