class_name CombatSysFighter
extends RefCounted
## One fighter's combat-systems state in CombatSys: stamina, poise, stagger, guard and parry window, dodge, and the
## combo chain. Every clock is an integer tick (CombatSysData.tick_hz). A player fighter carries its player_slot;
## an enemy carries slot -1 and its enemy kind (a data/combat/combat_systems.json telegraphs key).
##
## Nothing here reads the wall clock or draws a random number: CombatSys.step() advances it.

enum Phase { IDLE, WINDUP, ACTIVE, RECOVER }

var id := ""
var slot := -1                  # player_slot, or -1 for an NPC
var kind := "player"            # "player" or an enemy kind
var archetype := "arming_sword"
var profile := "tp"
var stance: StringName = &"guard"

var max_stamina := 100.0
var stamina := 100.0
var spent_tick := -100000       # last tick stamina was spent
var winded_until := -1          # winded while tick < winded_until

var max_poise := 58.0
var poise := 58.0
var poise_hit_tick := -100000
var stagger_until := -1         # staggered while tick < stagger_until
var stagger_cause := ""

var guard_up := false
var guard_up_tick := -100000
var guard_down_tick := -100000
var parry_start := -1           # tick the current parry window opened; -1: no window this raise

var dodge_tick := -100000       # tick the last dodge started
var dodge_ready_tick := 0       # no dodge before this tick
var iframes_f := 18
var live_rolling := false       # CombatSysLiveBridge: the live FSM was in DODGE last frame

var riposte_until := -1         # this fighter may riposte while tick < riposte_until

# Attack and combo chain.
var phase := Phase.IDLE
var phase_tick := 0             # tick the current phase began
var heavy := false
var timing := {"w": 16, "a": 6, "r": 20}
var combo_index := -1           # step of the attack in progress / last attack (-1: none)
var chain_from_f := 10
var buffered := false           # a press is waiting for the chain window
var buffered_heavy := false
var swing_seq := 0


func _init(p_id := "", p_slot := -1, p_kind := "player") -> void:
	id = p_id
	slot = p_slot
	kind = p_kind


func is_player() -> bool:
	return slot >= 0


func staggered(tick: int) -> bool:
	return tick < stagger_until


func winded(tick: int) -> bool:
	return tick < winded_until


func in_iframes(tick: int) -> bool:
	return tick >= dodge_tick and tick < dodge_tick + iframes_f


func attacking() -> bool:
	return phase != Phase.IDLE


func snapshot() -> Dictionary:
	return {
		"id": id, "slot": slot, "kind": kind, "archetype": archetype, "stance": String(stance),
		"stamina": snappedf(stamina, 0.001), "winded_until": winded_until, "spent_tick": spent_tick,
		"poise": snappedf(poise, 0.001), "max_poise": max_poise, "stagger_until": stagger_until, "stagger_cause": stagger_cause,
		"guard_up": guard_up, "guard_up_tick": guard_up_tick, "parry_start": parry_start,
		"dodge_tick": dodge_tick, "riposte_until": riposte_until,
		"phase": int(phase), "phase_tick": phase_tick, "heavy": heavy, "combo_index": combo_index, "buffered": buffered,
		"swing_seq": swing_seq,
	}
