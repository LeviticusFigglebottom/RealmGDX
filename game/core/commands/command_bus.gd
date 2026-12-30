class_name CommandBus
extends RefCounted
## Validates, journals and routes GameCommands (SIM_CONTRACT §20.2, MULTIPLAYER_READY rule 2).
##
## Flow: input source -> bus.submit(cmd) -> [validate: op known, args plain + shaped, slot owns actor,
## client_seq = last+1] -> queue -> bus.flush(tick) sorts (arrival, slot, client_seq) and dispatches:
##   SIM    -> sim_sink.call(cmd)  (default: Chronicle.submit(actor_id, op, args, client_seq) if bound, else the
##             local journal only)
##   BUBBLE -> the executor registered for cmd.actor_id (RigActor.execute(cmd)); one executor per actor id,
##             shared by players and NPCs.
## Not an autoload: the integrator owns one bus per world (host). Clients in a future network build send the
## same encoded commands to the host's bus.

signal rejected(cmd: GameCommand, reason: String)
signal dispatched(cmd: GameCommand)

var slots: PlayerSlots
var chronicle: Object = null          # optional Chronicle with submit(actor_id, op, args, client_seq)
var sim_sink: Callable                # override for SIM commands (tests)
var arrival := 0                      # current arrival stamp (the host's physics frame / tick)
var journal: Array[PackedByteArray] = []   # every accepted command, encoded, in apply order
var keep_journal := true
var _queue: Array[GameCommand] = []
var _exec: Dictionary = {}            # actor_id -> Callable(cmd) -> void
var _npc_seq: Dictionary = {}         # actor_id -> last seq for non-player issuers
var reject_log: Array[String] = []


func _init(p_slots: PlayerSlots = null) -> void:
	slots = p_slots if p_slots != null else PlayerSlots.new()


## Registers the executor for an actor (RigActor.execute). Players and NPCs both register.
func register_actor(actor_id: int, exec: Callable) -> void:
	_exec[actor_id] = exec


func unregister_actor(actor_id: int) -> void:
	_exec.erase(actor_id)


func has_actor(actor_id: int) -> bool:
	return _exec.has(actor_id)


## Validates and queues. Returns "" on success, else the reason (also emitted via `rejected`).
func submit(cmd: GameCommand) -> String:
	var why := CommandOps.check_args(cmd.op, cmd.args)
	if why == "" and cmd.slot >= 0:
		if slots.person_of(cmd.slot) != cmd.actor_id:
			why = "slot %d does not own actor %d" % [cmd.slot, cmd.actor_id]
		else:
			why = slots.accept_seq(cmd.slot, cmd.client_seq)
	elif why == "":
		# Non-player issuers (NPC brains) must not drive a player's actor.
		if slots.slot_of(cmd.actor_id) >= 0:
			why = "actor %d belongs to a player slot" % cmd.actor_id
		else:
			var last := int(_npc_seq.get(cmd.actor_id, 0))
			if cmd.client_seq == 0:
				cmd.client_seq = last + 1
			_npc_seq[cmd.actor_id] = cmd.client_seq
	if why != "":
		if reject_log.size() < 2000:
			reject_log.append("%s: %s" % [cmd, why])
		rejected.emit(cmd, why)
		return why
	cmd.arrival = arrival
	_queue.append(cmd)
	return ""


## Sorts and dispatches every queued command. Returns the number dispatched.
func flush() -> int:
	if _queue.is_empty():
		return 0
	var q := _queue
	_queue = []
	q.sort_custom(GameCommand.order)
	for c in q:
		if keep_journal:
			journal.append(c.encode())
		if CommandOps.route(c.op) == CommandOps.Route.SIM:
			if sim_sink.is_valid():
				sim_sink.call(c)
			elif chronicle != null and chronicle.has_method(&"submit"):
				chronicle.call(&"submit", c.actor_id, c.op, c.args, c.client_seq)
		else:
			var ex: Callable = _exec.get(c.actor_id, Callable())
			if ex.is_valid():
				ex.call(c)
		dispatched.emit(c)
	return q.size()


## Dispatches what is queued, then stamps later submissions with p_arrival (call once per physics frame).
func step(p_arrival: int) -> int:
	var n := flush()
	arrival = p_arrival
	return n


## Hash of the journal (determinism checks in tests).
func journal_hash() -> int:
	var h := 1469598103934665603
	for b in journal:
		h = hash([h, b])
	return h


## True when `who` already answers SIM commands on this bus: it is the sim_sink's own object, or one further down the chain
## (each link keeps the sink it replaced in `_prev_sink`). A link that puts itself on top a second time would call itself
## round and round.
func sink_has(who: Object) -> bool:
	var at: Callable = sim_sink
	for _i in 32:
		var o: Object = at.get_object() if at.is_valid() else null
		if o == null:
			return false
		if o == who:
			return true
		var below: Variant = o.get(&"_prev_sink")
		if not (below is Callable):
			return false
		at = below as Callable
	return true
