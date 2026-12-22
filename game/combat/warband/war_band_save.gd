class_name WarBandSave
extends RefCounted
## The war band saved with the journey: a GameSession subsystem adapter, `valley_warband`, in the TRVL chunk (mixed
## scope, as the slot's horses: a slot's band travels with it). Per player slot: WarBand.slot_to_dict (members with
## their health in tenths, the order in force, the HOLD point in centimetres, battle morale in milli-units). JSON keeps
## whole numbers exact, so Continue gives back the same bytes. The members' bodies are not saved: ValleyWarBand puts
## them back at their places around the leader.
##
## The WarBand itself lives on the session (meta `warband`), so a load can fill it before the valley's node exists.

const META := &"warband"
const META_ADAPTER := &"warband_save"


class Adapter extends RefCounted:
	var band: WarBand = null

	func save_chunk_tag() -> String:
		return "TRVL"

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		return {"schema_version": WarBand.SCHEMA_VERSION}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_warband shared section is not a Dictionary"}
		return {"ok": true, "error": ""}

	func to_dict(slot: int) -> Dictionary:
		return band.slot_to_dict(slot) if band != null else {}

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_warband[%d] is not a Dictionary" % slot}
		if band == null:
			return {"ok": true, "error": ""}
		var r := band.slot_from_dict(slot, d as Dictionary)
		if not bool(r.get("ok", false)):
			return {"ok": false, "error": "valley_warband[%d]: %s" % [slot, String(r.get("error", ""))]}
		return r

	## GameSession snapshot/rollback around a load.
	func begin_staged_load() -> void:
		if band != null:
			for s: int in band.slots():
				band.slot_from_dict(s, {})


## The session's band (created on first use, seeded with the session's world seed).
static func band_of(session: Object) -> WarBand:
	if session == null:
		return null
	if session.has_meta(META):
		var b: Variant = session.get_meta(META)
		if b is WarBand:
			return b as WarBand
	var seed_v: Variant = session.get(&"world_seed")
	var band := WarBand.new(int(seed_v) if seed_v != null else 1)
	session.set_meta(META, band)
	return band


static func adapter_of(session: Object) -> Adapter:
	if session == null:
		return null
	if session.has_meta(META_ADAPTER):
		var a_v: Variant = session.get_meta(META_ADAPTER)
		if a_v is Adapter:
			return a_v as Adapter
	var a := Adapter.new()
	a.band = band_of(session)
	session.set_meta(META_ADAPTER, a)
	return a


## ValleySession._register_session_subsystems.
static func register(session: Object) -> void:
	var gs: Variant = session.get(&"game_session")
	if gs != null:
		(gs as Object).call(&"register_subsystem", "valley_warband", adapter_of(session))


## Every slot's band as it stands (slot -> WarBand.slot_to_dict): taken before a load clears it, so a load that
## fails (no quick save on disk, a refused file) gives the band back instead of leaving the player alone.
static func snapshot(session: Object) -> Dictionary:
	var out := {}
	var b := band_of(session)
	if b != null:
		for s: int in b.slots():
			out[s] = b.slot_to_dict(s)
	return out


## Puts back a snapshot() after a failed load.
static func restore(session: Object, snap: Dictionary) -> void:
	var b := band_of(session)
	if b == null:
		return
	for s: int in snap.keys():
		b.slot_from_dict(int(s), snap[s] as Dictionary)


## ValleySession.load_valley, before anything is read: a save without a band leaves none.
static func begin_load(session: Object) -> void:
	var a := adapter_of(session)
	if a != null:
		a.begin_staged_load()
