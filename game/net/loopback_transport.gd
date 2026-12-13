class_name LoopbackTransport
extends RefCounted
## Deterministic in-memory simulated network fabric (`docs/MULTIPLAYER_READY.md`).
##
## Features:
##   - Supports 2..4 peers (`HOST_PEER_ID = 0`, remote peers `1..3`)
##   - 100% deterministic via `RealmRng` (ZERO raw engine RNG, ZERO wall-clock nondeterminism)
##   - Configurable per-link latency (ticks), jitter/reordering (ticks), deterministic packet drop
##     (basis points 0..10000), reliable ARQ retransmit + deduplication, and same-tick delivery reversal
##   - Deterministic bandwidth metering (bytes/s over a 1.0s simulated window), RTT, jitter & drop stats
##   - Raw frame injection hook for hostile-packet negative controls
##   - ZERO player singletons, ZERO `var_to_bytes`.

const HOST_PEER_ID := 0
const MAX_PEERS := 4
const TICK_MS := 50                   # 20 network ticks = 1 simulated second
const WINDOW_TICKS := 20              # 1.0s rolling bandwidth window
const ACK_OVERHEAD_BYTES := 16
const MAX_RETRANSMIT_ATTEMPTS := 12

var rng_seed: int = 1337
var net_tick: int = 0
var _draw_counter: int = 0
var _peers: Dictionary = {}           # peer_id (int) -> Dictionary metadata
var _link_cfg: Dictionary = {}        # peer_id (int) -> link profile Dictionary
var _next_tseq: Dictionary = {}       # "from->to" -> int
var _delivered_tseq: Dictionary = {}  # "from->to" -> Dictionary{tseq: true}
var _max_arrived_tseq: Dictionary = {} # "from->to" -> int (for reorder detection)
var _in_flight_reliable: Dictionary = {} # "from->to|tseq" -> Dictionary
var _wire_queue: Array[Dictionary] = []  # scheduled wire arrivals (data + ack)
var _inbox: Dictionary = {}           # peer_id (int) -> Array[Dictionary]
var _stats: Dictionary = {}           # peer_id (int) -> telemetry Dictionary
var _tx_window: Dictionary = {}       # peer_id (int) -> Array[{"tick": int, "bytes": int}]
var _rx_window: Dictionary = {}       # peer_id (int) -> Array[{"tick": int, "bytes": int}]
var _delivery_seq: int = 0            # monotonic insertion counter for deterministic tie-breaks


func _init(p_seed: int = 1337) -> void:
	rng_seed = p_seed
	register_peer(HOST_PEER_ID, "Host")


static func default_link_config() -> Dictionary:
	return {
		"base_latency_ticks": 1,
		"jitter_ticks": 0,
		"drop_rate_bps": 0,
		"retransmit_ticks": 4,
		"reverse_delivery_order": false,
		"bandwidth_budget_bps": 65536,
	}


func register_peer(peer_id: int, label: String = "") -> bool:
	if peer_id < 0 or peer_id >= MAX_PEERS:
		return false
	if not _peers.has(peer_id):
		_peers[peer_id] = {
			"peer_id": peer_id,
			"label": label if label != "" else ("Host" if peer_id == HOST_PEER_ID else "Peer %d" % peer_id),
			"connected": true,
		}
		_link_cfg[peer_id] = default_link_config()
		_inbox[peer_id] = []
		_tx_window[peer_id] = []
		_rx_window[peer_id] = []
		_stats[peer_id] = _new_peer_stats()
	else:
		(_peers[peer_id] as Dictionary)["connected"] = true
		if label != "":
			(_peers[peer_id] as Dictionary)["label"] = label
	return true


func unregister_peer(peer_id: int) -> void:
	if _peers.has(peer_id):
		(_peers[peer_id] as Dictionary)["connected"] = false


func is_peer_registered(peer_id: int) -> bool:
	return _peers.has(peer_id) and bool((_peers[peer_id] as Dictionary).get("connected", false))


func registered_peer_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _peers.keys():
		var pid := int(k)
		if is_peer_registered(pid):
			out.append(pid)
	out.sort()
	return out


func configure_link(peer_id: int, cfg: Dictionary) -> void:
	if not _link_cfg.has(peer_id):
		_link_cfg[peer_id] = default_link_config()
	var dst: Dictionary = _link_cfg[peer_id]
	if cfg.has("base_latency_ticks"):
		dst["base_latency_ticks"] = maxi(1, int(cfg["base_latency_ticks"]))
	if cfg.has("jitter_ticks"):
		dst["jitter_ticks"] = maxi(0, int(cfg["jitter_ticks"]))
	if cfg.has("drop_rate_bps"):
		dst["drop_rate_bps"] = clampi(int(cfg["drop_rate_bps"]), 0, 10000)
	if cfg.has("retransmit_ticks"):
		dst["retransmit_ticks"] = maxi(2, int(cfg["retransmit_ticks"]))
	else:
		dst["retransmit_ticks"] = maxi(3, int(dst["base_latency_ticks"]) * 2 + int(dst["jitter_ticks"]) + 1)
	if cfg.has("reverse_delivery_order"):
		dst["reverse_delivery_order"] = bool(cfg["reverse_delivery_order"])
	if cfg.has("bandwidth_budget_bps"):
		dst["bandwidth_budget_bps"] = maxi(1024, int(cfg["bandwidth_budget_bps"]))


func configure_all_links(cfg: Dictionary) -> void:
	for k in _peers.keys():
		configure_link(int(k), cfg)


func get_link_config(peer_id: int) -> Dictionary:
	return (_link_cfg.get(peer_id, default_link_config()) as Dictionary).duplicate(true)


static func _new_peer_stats() -> Dictionary:
	return {
		"packets_sent": 0,
		"packets_received": 0,
		"packets_dropped": 0,
		"packets_retransmitted": 0,
		"packets_reordered": 0,
		"duplicates_suppressed": 0,
		"bytes_sent": 0,
		"bytes_received": 0,
		"tx_bps": 0,
		"rx_bps": 0,
		"rtt_samples": 0,
		"rtt_sum_ms": 0,
		"avg_rtt_ms": 0,
		"last_rtt_ms": 0,
		"max_rtt_ms": 0,
		"jitter_ms": 0,
		"prev_rtt_ms": -1,
		"jitter_sum_ms": 0,
		"jitter_samples": 0,
	}


static func _chan_key(from_peer: int, to_peer: int) -> String:
	return "%d->%d" % [from_peer, to_peer]


static func _flight_key(from_peer: int, to_peer: int, tseq: int) -> String:
	return "%d->%d|%d" % [from_peer, to_peer, tseq]


func _link_for_pair(from_peer: int, to_peer: int) -> Dictionary:
	# Remote client's link profile governs both uplink (client->host) and downlink (host->client).
	var remote := to_peer if from_peer == HOST_PEER_ID else from_peer
	return _link_cfg.get(remote, default_link_config()) as Dictionary


func _draw_roll(channel_hash: int, hi_inclusive: int) -> int:
	_draw_counter += 1
	return RealmRng.draw_int_range(rng_seed, channel_hash, RealmRng.STREAM_SYS_DIAG, net_tick, _draw_counter, 0, hi_inclusive)


## Sends a framed RLMNET/1 packet from `from_peer` to `to_peer` over the deterministic simulated wire.
## Returns transport sequence id (>0) or -1 if peer is unregistered.
func send_frame(from_peer: int, to_peer: int, raw_bytes: PackedByteArray, reliable: bool = true) -> int:
	if not is_peer_registered(from_peer) or not is_peer_registered(to_peer):
		return -1
	var ck := _chan_key(from_peer, to_peer)
	var tseq := int(_next_tseq.get(ck, 0)) + 1
	_next_tseq[ck] = tseq

	var payload := raw_bytes.duplicate()
	if reliable:
		var fk := _flight_key(from_peer, to_peer, tseq)
		_in_flight_reliable[fk] = {
			"from_peer": from_peer,
			"to_peer": to_peer,
			"tseq": tseq,
			"bytes": payload,
			"first_send_tick": net_tick,
			"last_send_tick": net_tick,
			"attempts": 1,
		}

	_emit_wire_packet(from_peer, to_peer, tseq, payload, reliable, false, 1)
	return tseq


## Injects arbitrary raw (potentially hostile/corrupt) bytes directly onto the wire without reliable ARQ.
func inject_raw_frame(from_peer: int, to_peer: int, raw_bytes: PackedByteArray) -> bool:
	if not _peers.has(to_peer):
		return false
	_delivery_seq += 1
	_wire_queue.append({
		"is_ack": false,
		"reliable": false,
		"from_peer": from_peer,
		"to_peer": to_peer,
		"tseq": 0,
		"bytes": raw_bytes.duplicate(),
		"send_tick": net_tick,
		"deliver_tick": net_tick + 1,
		"order_seq": _delivery_seq,
	})
	return true


func _emit_wire_packet(
	from_peer: int,
	to_peer: int,
	tseq: int,
	payload: PackedByteArray,
	reliable: bool,
	is_ack: bool,
	attempt: int
) -> void:
	var cfg := _link_for_pair(from_peer, to_peer)
	var byte_len := ACK_OVERHEAD_BYTES if is_ack else payload.size()

	var tx_st: Dictionary = _stats[from_peer]
	tx_st["packets_sent"] = int(tx_st["packets_sent"]) + 1
	tx_st["bytes_sent"] = int(tx_st["bytes_sent"]) + byte_len
	(_tx_window[from_peer] as Array).append({"tick": net_tick, "bytes": byte_len})

	var drop_bps := int(cfg.get("drop_rate_bps", 0))
	var chan_h := RealmRng.hash_string("%d->%d|%d|%d" % [from_peer, to_peer, tseq, attempt])
	var dropped := false
	if drop_bps > 0:
		if drop_bps >= 10000:
			dropped = true
		elif not (reliable and attempt >= MAX_RETRANSMIT_ATTEMPTS):
			dropped = _draw_roll(chan_h, 9999) < drop_bps

	if dropped:
		tx_st["packets_dropped"] = int(tx_st["packets_dropped"]) + 1
		if not is_ack and _stats.has(to_peer):
			var rx_st_d: Dictionary = _stats[to_peer]
			rx_st_d["packets_dropped"] = int(rx_st_d["packets_dropped"]) + 1
		return

	var base_lat := maxi(1, int(cfg.get("base_latency_ticks", 1)))
	var jit := maxi(0, int(cfg.get("jitter_ticks", 0)))
	var delta := 0
	if jit > 0:
		delta = _draw_roll(chan_h ^ 0x5A5A, jit * 2) - jit
	var one_way := maxi(1, base_lat + delta)
	_delivery_seq += 1
	_wire_queue.append({
		"is_ack": is_ack,
		"reliable": reliable,
		"from_peer": from_peer,
		"to_peer": to_peer,
		"tseq": tseq,
		"bytes": payload,
		"send_tick": net_tick,
		"deliver_tick": net_tick + one_way,
		"order_seq": _delivery_seq,
	})


## Advances the simulated network clock by 1 deterministic tick (`TICK_MS` = 50 ms),
## delivering due frames, processing transport ACKs, firing retransmits, and updating bandwidth meters.
func step_network() -> int:
	net_tick += 1
	var due: Array[Dictionary] = []
	var keep: Array[Dictionary] = []
	for pkt: Dictionary in _wire_queue:
		if int(pkt["deliver_tick"]) <= net_tick:
			due.append(pkt)
		else:
			keep.append(pkt)
	_wire_queue = keep

	# Deterministic delivery order (optionally reversed per link config for arrival-order invariance tests)
	due.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca := _link_for_pair(int(a["from_peer"]), int(a["to_peer"]))
		var rev := bool(ca.get("reverse_delivery_order", false))
		if rev:
			return int(a["order_seq"]) > int(b["order_seq"])
		return int(a["order_seq"]) < int(b["order_seq"])
	)

	var delivered_data := 0
	for pkt: Dictionary in due:
		var from_p := int(pkt["from_peer"])
		var to_p := int(pkt["to_peer"])
		if not is_peer_registered(to_p):
			continue
		var tseq := int(pkt["tseq"])
		var is_ack := bool(pkt["is_ack"])
		var reliable := bool(pkt["reliable"])
		var byte_len := ACK_OVERHEAD_BYTES if is_ack else (pkt["bytes"] as PackedByteArray).size()

		var rx_st: Dictionary = _stats[to_p]
		rx_st["packets_received"] = int(rx_st["packets_received"]) + 1
		rx_st["bytes_received"] = int(rx_st["bytes_received"]) + byte_len
		(_rx_window[to_p] as Array).append({"tick": net_tick, "bytes": byte_len})

		if is_ack:
			# Transport ACK arriving back at original sender `to_p` for data sent to `from_p`
			var fk := _flight_key(to_p, from_p, tseq)
			if _in_flight_reliable.has(fk):
				var entry: Dictionary = _in_flight_reliable[fk]
				var rtt_ticks := maxi(1, net_tick - int(entry["first_send_tick"]))
				var rtt_ms := rtt_ticks * TICK_MS
				_record_rtt(to_p, rtt_ms)
				_record_rtt(from_p, rtt_ms)
				_in_flight_reliable.erase(fk)
			continue

		# Data packet delivery
		var ck := _chan_key(from_p, to_p)
		if reliable and tseq > 0:
			if not _delivered_tseq.has(ck):
				_delivered_tseq[ck] = {}
			var seen_map: Dictionary = _delivered_tseq[ck]
			# Always send transport ACK back (even on duplicate, in case previous ACK was dropped)
			_emit_wire_packet(to_p, from_p, tseq, PackedByteArray(), false, true, 1)
			if seen_map.has(tseq):
				rx_st["duplicates_suppressed"] = int(rx_st["duplicates_suppressed"]) + 1
				continue
			seen_map[tseq] = true
			var prev_max := int(_max_arrived_tseq.get(ck, 0))
			if tseq < prev_max:
				rx_st["packets_reordered"] = int(rx_st["packets_reordered"]) + 1
			elif tseq > prev_max:
				_max_arrived_tseq[ck] = tseq

		(_inbox[to_p] as Array).append({
			"from_peer": from_p,
			"to_peer": to_p,
			"tseq": tseq,
			"bytes": pkt["bytes"],
			"send_tick": int(pkt["send_tick"]),
			"deliver_tick": net_tick,
		})
		delivered_data += 1

	# Reliable ARQ retransmissions (sorted keys for 100% deterministic draw order)
	var fkeys := _in_flight_reliable.keys()
	fkeys.sort()
	for fk_v in fkeys:
		var fk := String(fk_v)
		var entry: Dictionary = _in_flight_reliable[fk]
		var from_p := int(entry["from_peer"])
		var to_p := int(entry["to_peer"])
		if not is_peer_registered(from_p) or not is_peer_registered(to_p):
			_in_flight_reliable.erase(fk)
			continue
		var cfg := _link_for_pair(from_p, to_p)
		var rto := maxi(2, int(cfg.get("retransmit_ticks", 4)))
		if (net_tick - int(entry["last_send_tick"])) >= rto:
			var att := int(entry["attempts"]) + 1
			if att > MAX_RETRANSMIT_ATTEMPTS + 2:
				_in_flight_reliable.erase(fk)
				continue
			entry["attempts"] = att
			entry["last_send_tick"] = net_tick
			var st_tx: Dictionary = _stats[from_p]
			st_tx["packets_retransmitted"] = int(st_tx["packets_retransmitted"]) + 1
			_emit_wire_packet(from_p, to_p, int(entry["tseq"]), entry["bytes"], true, false, att)

	_refresh_bandwidth_meters()
	return delivered_data


func _record_rtt(peer_id: int, rtt_ms: int) -> void:
	if not _stats.has(peer_id):
		return
	var st: Dictionary = _stats[peer_id]
	var prev := int(st["prev_rtt_ms"])
	if prev >= 0:
		var diff := absi(rtt_ms - prev)
		st["jitter_sum_ms"] = int(st["jitter_sum_ms"]) + diff
		st["jitter_samples"] = int(st["jitter_samples"]) + 1
		st["jitter_ms"] = int(st["jitter_sum_ms"]) / maxi(1, int(st["jitter_samples"]))
	st["prev_rtt_ms"] = rtt_ms
	st["last_rtt_ms"] = rtt_ms
	st["max_rtt_ms"] = maxi(int(st["max_rtt_ms"]), rtt_ms)
	st["rtt_samples"] = int(st["rtt_samples"]) + 1
	st["rtt_sum_ms"] = int(st["rtt_sum_ms"]) + rtt_ms
	st["avg_rtt_ms"] = int(st["rtt_sum_ms"]) / maxi(1, int(st["rtt_samples"]))


func _refresh_bandwidth_meters() -> void:
	var cutoff := net_tick - WINDOW_TICKS
	for k in _peers.keys():
		var pid := int(k)
		var tx_arr: Array = _tx_window[pid]
		var tx_keep: Array = []
		var tx_sum := 0
		for item_v in tx_arr:
			var item: Dictionary = item_v
			if int(item["tick"]) > cutoff:
				tx_keep.append(item)
				tx_sum += int(item["bytes"])
		_tx_window[pid] = tx_keep

		var rx_arr: Array = _rx_window[pid]
		var rx_keep: Array = []
		var rx_sum := 0
		for item_v in rx_arr:
			var item: Dictionary = item_v
			if int(item["tick"]) > cutoff:
				rx_keep.append(item)
				rx_sum += int(item["bytes"])
		_rx_window[pid] = rx_keep

		var st: Dictionary = _stats[pid]
		st["tx_bps"] = tx_sum
		st["rx_bps"] = rx_sum


## Pops all arrived raw packets waiting for `peer_id`.
func poll_inbox(peer_id: int) -> Array[Dictionary]:
	if not _inbox.has(peer_id):
		return []
	var arr: Array = _inbox[peer_id]
	var out: Array[Dictionary] = []
	for item_v in arr:
		out.append(item_v as Dictionary)
	_inbox[peer_id] = []
	return out


func has_pending_traffic() -> bool:
	if not _wire_queue.is_empty() or not _in_flight_reliable.is_empty():
		return true
	for k in _inbox.keys():
		if not (_inbox[k] as Array).is_empty():
			return true
	return false


func pending_reliable_count() -> int:
	return _in_flight_reliable.size()


func peer_telemetry(peer_id: int) -> Dictionary:
	var st: Dictionary = (_stats.get(peer_id, _new_peer_stats()) as Dictionary).duplicate(true)
	var cfg := get_link_config(peer_id)
	var sent := int(st["packets_sent"])
	var dropped := int(st["packets_dropped"])
	var drop_permille := (dropped * 1000) / maxi(1, sent)
	st["peer_id"] = peer_id
	st["drop_permille"] = drop_permille
	st["drop_rate_cfg_bps"] = int(cfg["drop_rate_bps"])
	st["base_latency_ms"] = int(cfg["base_latency_ticks"]) * TICK_MS * 2
	st["bandwidth_budget_bps"] = int(cfg["bandwidth_budget_bps"])
	return st


func export_telemetry() -> Dictionary:
	var peers_out: Dictionary = {}
	var ids := registered_peer_ids()
	var total_tx_bytes := 0
	var total_rx_bytes := 0
	var total_tx_bps := 0
	var total_rx_bps := 0
	var total_dropped := 0
	var total_retrans := 0
	var total_reordered := 0
	for pid: int in ids:
		var pt := peer_telemetry(pid)
		peers_out[str(pid)] = pt
		total_tx_bytes += int(pt["bytes_sent"])
		total_rx_bytes += int(pt["bytes_received"])
		total_tx_bps += int(pt["tx_bps"])
		total_rx_bps += int(pt["rx_bps"])
		total_dropped += int(pt["packets_dropped"])
		total_retrans += int(pt["packets_retransmitted"])
		total_reordered += int(pt["packets_reordered"])
	return {
		"net_tick": net_tick,
		"sim_time_ms": net_tick * TICK_MS,
		"peer_count": ids.size(),
		"in_flight_wire": _wire_queue.size(),
		"in_flight_reliable": _in_flight_reliable.size(),
		"total_tx_bytes": total_tx_bytes,
		"total_rx_bytes": total_rx_bytes,
		"total_tx_bps": total_tx_bps,
		"total_rx_bps": total_rx_bps,
		"total_dropped": total_dropped,
		"total_retransmitted": total_retrans,
		"total_reordered": total_reordered,
		"peers": peers_out,
	}
