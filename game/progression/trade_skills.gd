class_name TradeSkills
extends RefCounted
## B2 (cloud X skills): the trades a player raises by working at a real station, and what each level is felt as.
## The levels themselves live in ItemLedger knowledge.skills ("craft", "cooking", "alchemy"; LDGR chunk); this
## file only holds the rules both the valley (ValleySkillsLife) and the Character sheet read, so they agree.
##
##   smithy shift (ValleySurfaces day_labour, workplace smithy)  -> "craft" + SHIFT_GAIN, never past SHIFT_TEACH_CAP
##   felt: the smith pays a skilled hand more, shift_bonus_cp(level) copper on top of the wage (0..MAX_SHIFT_BONUS_CP)
## Bounded: a shift is six world hours of the clock; plain shifts stop teaching at SHIFT_TEACH_CAP.

const SHIFT_GAIN := 1.5
const SHIFT_TEACH_CAP := 60.0
const MAX_SHIFT_BONUS_CP := 12

## Station -> the trade it teaches (ValleySurfaces.WORKPLACES ids).
const WORK_FOR_SKILL := {
	"smithy": "craft",
}


## Copper a shift pays on top of the wage for a hand of trade level `level` (one per 8 levels above 20, capped).
static func shift_bonus_cp(level: float) -> int:
	return clampi(int(floor((level - 20.0) / 8.0)), 0, MAX_SHIFT_BONUS_CP)


## The level the next copper of shift bonus asks for (-1 at the cap).
static func next_bonus_level(level: float) -> int:
	var b := shift_bonus_cp(level)
	if b >= MAX_SHIFT_BONUS_CP:
		return -1
	return 20 + (b + 1) * 8


## The slot's trade level from the item ledger (0.0 when unknown).
static func level_of(ledger: ItemLedger, player_slot: int, skill_id: String) -> float:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return 0.0
	var kn: Variant = ledger.slot_state(player_slot).get("knowledge", {})
	if not (kn is Dictionary) or not ((kn as Dictionary).get("skills") is Dictionary):
		return 0.0
	return float(((kn as Dictionary)["skills"] as Dictionary).get(skill_id, 0.0))
