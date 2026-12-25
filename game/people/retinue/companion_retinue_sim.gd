class_name CompanionRetinueSim
extends RefCounted
## Deterministic `$i64` Fixed-Point Companion Campfire Relationships, Sworn Retinue Loyalty Arcs
## & Tactical Formation Morale Simulator (`game/people/retinue/companion_retinue_sim.gd`).
##
## Guarantees:
##   - Pure `$i64` integer fixed-point milli-unit arithmetic (`MILLI = 1000`) & counter-based `RealmRng`
##     streams — ZERO `randf()` / `randi()` / `RandomNumberGenerator`, ZERO float drift, ZERO NaN.
##   - Multi-slot `PlayerSlots` architecture (ZERO `player_id = 0` singleton assumptions; every slot
##     owns an independent retinue, companion roster, approval ledger, campfire rapport table, active
##     tactical formation, battle morale gauge, verified SFX queue, and isolated `CaptionStrip` feed).
##   - 6 Rich Medieval Companion Archetypes (`shieldbearer_veteran`, `hedge_chirurgeon`,
##     `disgraced_scholar`, `poacher_scout`, `wandering_friar`, `guild_artificer`) with 4 personality
##     axes (`lawfulness`, `mercy`, `greed`, `courage`), personal quest hooks, passive party perks,
##     and G-33 colour-blind-safe geometric role emblems.
##   - Deed-reactive approval FSM (`disillusioned` -> `confronts_player` / `deserted` vs
##     `hired_hand` -> `trusted_companion` -> `sworn_shield` -> `blood_oath` with last-stand immunity).
##   - 5 Tactical Formations (`shield_wall`, `skirmish_loose`, `wedge_charge`,
##     `circle_protect_healer`, `ambush_crescent`) & `$i64` Battle-Morale engine (`0..100_000`).
##   - 100% verified audio cue mapping against `res://audio/sounds.json` (146 assets).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` (ZERO `var_to_bytes`, ZERO
##     `store_var`, ZERO `FileAccess` writes) + canonical SHA-256 `state_digest()`.

const SCHEMA_FORMAT := "realm-companion-retinue-sim/1"
const SCHEMA_VERSION := 1
const MILLI := 1000

const APPROVAL_MIN := -1000
const APPROVAL_MAX := 1000
const DISILLUSIONED_THRESHOLD := -300
const CONFRONTS_THRESHOLD := -550
const DESERTED_THRESHOLD := -750
const TRUSTED_THRESHOLD := 200
const SWORN_SHIELD_THRESHOLD := 500
const BLOOD_OATH_THRESHOLD := 800

const MORALE_MIN := 0
const MORALE_MAX := 100000
const MORALE_DEFAULT := 78000
const MORALE_STEADY_MIN := 70000
const MORALE_SHAKEN_MIN := 40000
const MORALE_WAVERING_MIN := 15000

const MAX_CAPTIONS_PER_SLOT := 48
const MAX_AUDIO_QUEUE_PER_SLOT := 64
const MAX_HISTORY_PER_SLOT := 64

const ARCHETYPE_ORDER: Array[String] = [
	"shieldbearer_veteran",
	"hedge_chirurgeon",
	"disgraced_scholar",
	"poacher_scout",
	"wandering_friar",
	"guild_artificer",
]

const FORMATION_ORDER: Array[String] = [
	"shield_wall",
	"skirmish_loose",
	"wedge_charge",
	"circle_protect_healer",
	"ambush_crescent",
]

const DEED_ORDER: Array[String] = [
	"charity_alms",
	"mercy_spared",
	"rescue_traveller",
	"theft_pilfer",
	"oath_broken",
	"cruel_extortion",
	"honour_duel",
	"shared_campfire_feast",
]

const LOYALTY_TIERS: Array[String] = [
	"deserted",
	"confronts_player",
	"disillusioned",
	"hired_hand",
	"trusted_companion",
	"sworn_shield",
	"blood_oath",
]

## G-33 colour-blind-safe distinct geometric role & formation emblems.
const ROLE_EMBLEMS := {
	"shield_hexagon": {
		"emblem_id": "shield_hexagon",
		"shape_kind": "hexagon_shield",
		"badge_token": "[#]",
		"label": "Shield Hexagon (Vanguard)",
		"accent_hex": "#6cbcf5",
		"cb_pattern": "vertical_pales",
	},
	"cross_chalice": {
		"emblem_id": "cross_chalice",
		"shape_kind": "chalice_cross",
		"badge_token": "(+)",
		"label": "Cross Chalice (Chirurgeon)",
		"accent_hex": "#5ee6a2",
		"cb_pattern": "cross_hatch",
	},
	"scroll_diamond": {
		"emblem_id": "scroll_diamond",
		"shape_kind": "diamond_scroll",
		"badge_token": "<S>",
		"label": "Scroll Diamond (Lore & Ward)",
		"accent_hex": "#b49eff",
		"cb_pattern": "diagonal_bars",
	},
	"arrow_chevron": {
		"emblem_id": "arrow_chevron",
		"shape_kind": "chevron_arrow",
		"badge_token": ">>",
		"label": "Arrow Chevron (Scout & Flank)",
		"accent_hex": "#92e45c",
		"cb_pattern": "chevrons",
	},
	"lantern_circle": {
		"emblem_id": "lantern_circle",
		"shape_kind": "circle_lantern",
		"badge_token": "(O)",
		"label": "Lantern Circle (Morale & Resolve)",
		"accent_hex": "#ffd15c",
		"cb_pattern": "concentric_rings",
	},
	"gear_octagon": {
		"emblem_id": "gear_octagon",
		"shape_kind": "octagon_gear",
		"badge_token": "{*}",
		"label": "Gear Octagon (Artificer & Siege)",
		"accent_hex": "#ff9a4a",
		"cb_pattern": "radial_spokes",
	},
}

## 6 Rich Medieval Companion Archetypes — every audio cue verified in `res://audio/sounds.json`.
const ARCHETYPE_DEFS := {
	"shieldbearer_veteran": {
		"archetype_id": "shieldbearer_veteran",
		"display_name": "Aldric Ironwall",
		"title": "Shieldbearer Veteran",
		"temperament": "Lawful / Courageous",
		"axes": {
			"lawfulness": 850,
			"mercy": 350,
			"greed": -400,
			"courage": 900,
		},
		"role_emblem": "shield_hexagon",
		"perk_id": "frontline_phalanx_aura",
		"perk_label": "Frontline Wall & Phalanx Aura",
		"perk_summary": "+18% Frontal Guard, -12% Flank Slip in Shield Wall",
		"perk_bonuses": {
			"frontal_defence_milli": 180,
			"flank_vulnerability_milli": -120,
			"missile_evasion_milli": 80,
			"healer_cover_milli": 90,
			"charge_shock_milli": 40,
		},
		"quest_id": "broken_standard_of_ashford",
		"quest_title": "Reclaim the Broken Standard of Ashford",
		"voice_cue": "cheer",
		"formation_cue": "clang_metal",
		"perk_cue": "impact_wood",
		"hurt_cue": "actor_humanoid_hurt",
		"down_cue": "actor_humanoid_death",
		"oath_line": "By oak and iron, my shield stands before your hearth until the last watch.",
		"confront_line": "I took your silver to guard the innocent, not to play brigand. Answer for this!",
		"last_stand_line": "Hold the ridge! Let them break against my board before they touch our banner!",
	},
	"hedge_chirurgeon": {
		"archetype_id": "hedge_chirurgeon",
		"display_name": "Bramwell of Mirebrook",
		"title": "Hedge Chirurgeon",
		"temperament": "Merciful / Lawful",
		"axes": {
			"lawfulness": 650,
			"mercy": 920,
			"greed": -550,
			"courage": 300,
		},
		"role_emblem": "cross_chalice",
		"perk_id": "battlefield_poultice_cleanse",
		"perk_label": "Battlefield Poultice & Poison Cleanse",
		"perk_summary": "+24% Healer Cover Synergy, Halves Downed-Ally Morale Shock",
		"perk_bonuses": {
			"frontal_defence_milli": 30,
			"flank_vulnerability_milli": -40,
			"missile_evasion_milli": 40,
			"healer_cover_milli": 240,
			"charge_shock_milli": 0,
		},
		"quest_id": "bitterroot_for_mirebrook",
		"quest_title": "Gather Pale Bitterroot for Mirebrook Lazaretto",
		"voice_cue": "talk_murmur",
		"formation_cue": "sip",
		"perk_cue": "spell_sanctity_cast",
		"hurt_cue": "actor_humanoid_hurt",
		"down_cue": "actor_humanoid_death",
		"oath_line": "While my satchel holds linen and feverfew, no comrade bleeds out in the mud.",
		"confront_line": "I mend the broken; I will not trail behind a captain who deals cruelty for sport!",
		"last_stand_line": "Keep your footing! I am binding wounds right behind your shields — stand firm!",
	},
	"disgraced_scholar": {
		"archetype_id": "disgraced_scholar",
		"display_name": "Iselda Vane",
		"title": "Disgraced Scholar",
		"temperament": "Curious / Cautious",
		"axes": {
			"lawfulness": 250,
			"mercy": 200,
			"greed": 300,
			"courage": -350,
		},
		"role_emblem": "scroll_diamond",
		"perk_id": "lore_ward_counter",
		"perk_label": "Lore Translation & Ward Counter",
		"perk_summary": "+22% Arcane/Missile Sight, Deciphers Old Barony Seals",
		"perk_bonuses": {
			"frontal_defence_milli": 40,
			"flank_vulnerability_milli": -80,
			"missile_evasion_milli": 140,
			"healer_cover_milli": 120,
			"charge_shock_milli": 60,
		},
		"quest_id": "burnt_codex_of_valen",
		"quest_title": "Recover the Burnt Codex of Valen Abbey",
		"voice_cue": "page_turn",
		"formation_cue": "spell_mind_cast",
		"perk_cue": "spell_earth_cast",
		"hurt_cue": "actor_humanoid_hurt",
		"down_cue": "actor_humanoid_death",
		"oath_line": "The abbey cast me out for reading forbidden margins; I pledge my mind to your banner.",
		"confront_line": "Reckless oaths and broken trusts ruin empires — and I refuse to share your footnote.",
		"last_stand_line": "I have traced their ward-sigil! Hold three paces more and their spell collapses!",
	},
	"poacher_scout": {
		"archetype_id": "poacher_scout",
		"display_name": "Corvin Briarfoot",
		"title": "Poacher Scout",
		"temperament": "Pragmatic / Nimble",
		"axes": {
			"lawfulness": -750,
			"mercy": -100,
			"greed": 550,
			"courage": 450,
		},
		"role_emblem": "arrow_chevron",
		"perk_id": "ambush_warning_spoor",
		"perk_label": "Ambush Warning & Spoor Bonus",
		"perk_summary": "-22% Flank Vulnerability, +18% Missile Evade & Ambush Shock",
		"perk_bonuses": {
			"frontal_defence_milli": 0,
			"flank_vulnerability_milli": -220,
			"missile_evasion_milli": 180,
			"healer_cover_milli": 30,
			"charge_shock_milli": 140,
		},
		"quest_id": "kingswood_bailiff_hounds",
		"quest_title": "Outwit the Bailiff's Hounds in Kingswood",
		"voice_cue": "laugh",
		"formation_cue": "wpn_ranged_release",
		"perk_cue": "step_grass",
		"hurt_cue": "actor_humanoid_hurt",
		"down_cue": "actor_humanoid_death",
		"oath_line": "Never swore to a lord before — but you split the venison fair. My bow is yours.",
		"confront_line": "Even poachers honour the camp-fire truce. Break another word and I vanish into the bracken!",
		"last_stand_line": "Two shafts left on the string — let the flankers come into the heather!",
	},
	"wandering_friar": {
		"archetype_id": "wandering_friar",
		"display_name": "Brother Oswin",
		"title": "Wandering Friar",
		"temperament": "Merciful / Devout",
		"axes": {
			"lawfulness": 780,
			"mercy": 950,
			"greed": -850,
			"courage": 600,
		},
		"role_emblem": "lantern_circle",
		"perk_id": "morale_chant_undead_resolve",
		"perk_label": "Morale Chant & Undead Resolve",
		"perk_summary": "+15% Chant Restoration, Halves Undead/Spirit Morale Terror",
		"perk_bonuses": {
			"frontal_defence_milli": 60,
			"flank_vulnerability_milli": -60,
			"missile_evasion_milli": 50,
			"healer_cover_milli": 160,
			"charge_shock_milli": 50,
		},
		"quest_id": "chapel_of_st_dunstin",
		"quest_title": "Consecrate the Flooded Chapel of St. Dunstin",
		"voice_cue": "spell_sanctity_cast",
		"formation_cue": "spell_sanctity_impact",
		"perk_cue": "ui_notice_chime",
		"hurt_cue": "actor_humanoid_hurt",
		"down_cue": "actor_humanoid_death",
		"oath_line": "A pilgrim walks where mercy is needed; under your lantern I shall keep the vesper watch.",
		"confront_line": "Your deeds weigh heavy on this fellowship, Captain. Repent before our lantern goes cold!",
		"last_stand_line": "Lift your hearts! Neither iron nor restless shade shall scatter a sworn fellowship!",
	},
	"guild_artificer": {
		"archetype_id": "guild_artificer",
		"display_name": "Maren Copperhand",
		"title": "Guild Artificer",
		"temperament": "Greedy / Clever",
		"axes": {
			"lawfulness": 100,
			"mercy": -150,
			"greed": 880,
			"courage": 350,
		},
		"role_emblem": "gear_octagon",
		"perk_id": "field_repair_siege_munitions",
		"perk_label": "Field Repair & Siege Munitions",
		"perk_summary": "+20% Charge Shock & Shield Riveting (+12% Frontal Guard)",
		"perk_bonuses": {
			"frontal_defence_milli": 120,
			"flank_vulnerability_milli": -30,
			"missile_evasion_milli": 40,
			"healer_cover_milli": 40,
			"charge_shock_milli": 200,
		},
		"quest_id": "stolen_brass_escapement",
		"quest_title": "Retrieve the Stolen Brass Escapement from Foundry Guild",
		"voice_cue": "trader_hum",
		"formation_cue": "ui_coin_clink",
		"perk_cue": "clang_metal",
		"hurt_cue": "actor_humanoid_hurt",
		"down_cue": "actor_humanoid_death",
		"oath_line": "Best steel, sharp springs, and a captain who pays on the nail — count my hammer sworn.",
		"confront_line": "A broken contract is worse than cracked bronze. Settle accounts or I pack my forge-bag!",
		"last_stand_line": "Iron straps are riveted double! Brace shields — my brass bolts will crack their line!",
	},
}

## 8 Player Deeds driving axis-weighted approval shifts (pure `$i64` integer math).
const DEED_DEFS := {
	"charity_alms": {
		"label": "Shared Charity Alms",
		"lawfulness": 450,
		"mercy": 900,
		"greed": -750,
		"courage": 100,
		"base": 40,
		"audio_cue": "ui_coin_clink",
		"caption": "Alms pressed into the hands of weary roadfolk.",
	},
	"mercy_spared": {
		"label": "Spared Yielding Foe",
		"lawfulness": 350,
		"mercy": 950,
		"greed": -200,
		"courage": 250,
		"base": 30,
		"audio_cue": "spell_sanctity_cast",
		"caption": "Blade lowered — a defeated foe is granted mercy.",
	},
	"rescue_traveller": {
		"label": "Rescued Waylaid Traveller",
		"lawfulness": 650,
		"mercy": 850,
		"greed": -250,
		"courage": 850,
		"base": 65,
		"audio_cue": "cheer",
		"caption": "Waylaid travellers pulled safely behind the retinue shields.",
	},
	"theft_pilfer": {
		"label": "Pilfered Market Strongbox",
		"lawfulness": -950,
		"mercy": -300,
		"greed": 750,
		"courage": -150,
		"base": -40,
		"audio_cue": "door_locked",
		"caption": "A pilfered purse clinks quietly in the dusk.",
	},
	"oath_broken": {
		"label": "Broke Sworn Truce",
		"lawfulness": -1000,
		"mercy": -500,
		"greed": 150,
		"courage": -700,
		"base": -160,
		"audio_cue": "groan",
		"caption": "A sworn word shattered before witnesses.",
	},
	"cruel_extortion": {
		"label": "Cruel Village Extortion",
		"lawfulness": -750,
		"mercy": -1000,
		"greed": 850,
		"courage": -350,
		"base": -95,
		"audio_cue": "bars_rattle",
		"caption": "Cottagers forced to surrender their winter grain.",
	},
	"honour_duel": {
		"label": "Fought Honourable Duel",
		"lawfulness": 750,
		"mercy": 100,
		"greed": -100,
		"courage": 950,
		"base": 55,
		"audio_cue": "combat_parry",
		"caption": "Steel crossed cleanly under the ancient laws of combat.",
	},
	"shared_campfire_feast": {
		"label": "Shared Campfire Feast",
		"lawfulness": 200,
		"mercy": 400,
		"greed": 300,
		"courage": 200,
		"base": 115,
		"audio_cue": "mug_set",
		"caption": "Warm stew, roasted venison, and tankards passed around the watch-fire.",
	},
}

## 5 Tactical Party Formations (`$i64` milli-unit modifiers; `1000` = baseline `1.00x`).
const FORMATION_DEFS := {
	"shield_wall": {
		"formation_id": "shield_wall",
		"display_name": "Shield Wall",
		"short_code": "SHIELD_WALL",
		"role_emblem": "shield_hexagon",
		"frontal_defence_milli": 450,
		"flank_vulnerability_milli": 220,
		"missile_evasion_milli": 300,
		"healer_cover_milli": 280,
		"charge_shock_milli": -180,
		"march_speed_milli": 750,
		"morale_anchor_milli": 160,
		"audio_cue": "clang_metal",
		"callout": "Lock shields! Overlap rims and hold the ridge!",
	},
	"skirmish_loose": {
		"formation_id": "skirmish_loose",
		"display_name": "Skirmish Loose",
		"short_code": "SKIRMISH_LOOSE",
		"role_emblem": "arrow_chevron",
		"frontal_defence_milli": -150,
		"flank_vulnerability_milli": -280,
		"missile_evasion_milli": 420,
		"healer_cover_milli": -120,
		"charge_shock_milli": 120,
		"march_speed_milli": 1200,
		"morale_anchor_milli": 40,
		"audio_cue": "step_grass",
		"callout": "Spread five paces! Give archers nothing to volley at!",
	},
	"wedge_charge": {
		"formation_id": "wedge_charge",
		"display_name": "Wedge Charge",
		"short_code": "WEDGE_CHARGE",
		"role_emblem": "gear_octagon",
		"frontal_defence_milli": 120,
		"flank_vulnerability_milli": 350,
		"missile_evasion_milli": -160,
		"healer_cover_milli": -200,
		"charge_shock_milli": 550,
		"march_speed_milli": 1280,
		"morale_anchor_milli": 110,
		"audio_cue": "wpn_swing_heavy",
		"callout": "Form iron wedge! Drive straight through their center!",
	},
	"circle_protect_healer": {
		"formation_id": "circle_protect_healer",
		"display_name": "Circle Protect Healer",
		"short_code": "CIRCLE_HEALER",
		"role_emblem": "cross_chalice",
		"frontal_defence_milli": 280,
		"flank_vulnerability_milli": -420,
		"missile_evasion_milli": 140,
		"healer_cover_milli": 580,
		"charge_shock_milli": -300,
		"march_speed_milli": 620,
		"morale_anchor_milli": 220,
		"audio_cue": "impact_wood",
		"callout": "Ring the chirurgeon! Shields outward on every face!",
	},
	"ambush_crescent": {
		"formation_id": "ambush_crescent",
		"display_name": "Ambush Crescent",
		"short_code": "AMBUSH_CRESCENT",
		"role_emblem": "scroll_diamond",
		"frontal_defence_milli": -60,
		"flank_vulnerability_milli": -180,
		"missile_evasion_milli": 260,
		"healer_cover_milli": 80,
		"charge_shock_milli": 380,
		"march_speed_milli": 1120,
		"morale_anchor_milli": 90,
		"audio_cue": "wpn_ranged_release",
		"callout": "Draw the horns in silence — spring the crescent on my whistle!",
	},
}

## Canonical companion-to-companion campfire friction & banter pairs.
const FRICTION_PAIRS := [
	{
		"pair_id": "friar_vs_poacher",
		"comp_a": "wandering_friar",
		"comp_b": "poacher_scout",
		"initial_rapport": -240,
		"friction_topic": "Abbot's Venison vs Honest Broth",
		"banter_lines": [
			{"speaker": "wandering_friar", "text": "Corvin, that haunch smells suspiciously like the Abbot's royal hart."},
			{"speaker": "poacher_scout", "text": "The deer wore no mitre, Brother Oswin — and empty bellies care little for parchment deeds."},
		],
		"reconcile_lines": [
			{"speaker": "wandering_friar", "text": "Pass the salt then, you rogue; we shall say grace for the hunters and the hunted alike."},
			{"speaker": "poacher_scout", "text": "Fair bargain, Friar — next watch I leave half the snare catch by the chapel steps."},
		],
		"audio_cue": "talk_murmur",
		"reconcile_cue": "mug_set",
	},
	{
		"pair_id": "veteran_vs_artificer",
		"comp_a": "shieldbearer_veteran",
		"comp_b": "guild_artificer",
		"initial_rapport": -160,
		"friction_topic": "Ash-Wood Shields vs Brass Contraptions",
		"banter_lines": [
			{"speaker": "shieldbearer_veteran", "text": "Your sulfur springs rattle like loose wagon-pins, Maren. Give me honest ash and steel."},
			{"speaker": "guild_artificer", "text": "Honest ash splinters against plate, Aldric — my iron boss-rivets are why your board still holds!"},
		],
		"reconcile_lines": [
			{"speaker": "shieldbearer_veteran", "text": "Aye, your rivets held at the ford. Set a second iron band along my shield rim come dawn."},
			{"speaker": "guild_artificer", "text": "Now you speak sense, Veteran! Guild temper, no extra silver for sworn company."},
		],
		"audio_cue": "clang_metal",
		"reconcile_cue": "laugh",
	},
	{
		"pair_id": "chirurgeon_vs_scholar",
		"comp_a": "hedge_chirurgeon",
		"comp_b": "disgraced_scholar",
		"initial_rapport": -120,
		"friction_topic": "Herb Poultice vs Abbey Treatises",
		"banter_lines": [
			{"speaker": "hedge_chirurgeon", "text": "Put down that soot-stained folio, Iselda — fever breaks from willow bark, not Latin ink."},
			{"speaker": "disgraced_scholar", "text": "And yet this Valen margin warns which marsh-roots turn lethal when boiled in copper!"},
		],
		"reconcile_lines": [
			{"speaker": "hedge_chirurgeon", "text": "Show me that margin by the lantern, then — a wise healer never scorns a clean warning."},
			{"speaker": "disgraced_scholar", "text": "Gladly, Bramwell. Together we might outwit both the plague and the abbey censors."},
		],
		"audio_cue": "page_turn",
		"reconcile_cue": "sip",
	},
]

const MORALE_SHOCK_DEFS := {
	"ally_downed": {
		"base_drop": 26000,
		"label": "Ally Downed in Battle",
		"audio_cue": "actor_humanoid_death",
		"caption": "A companion falls — shock ripples through the line!",
	},
	"flank_ambush": {
		"base_drop": 22000,
		"label": "Flank Ambush",
		"audio_cue": "actor_humanoid_hurt",
		"caption": "Ambushers strike from the flank!",
	},
	"night_starvation": {
		"base_drop": 18000,
		"label": "Night Starvation & Cold",
		"audio_cue": "groan",
		"caption": "Empty packs and biting ridge wind sap the retinue's nerve.",
	},
	"undead_terror": {
		"base_drop": 24000,
		"label": "Undead Barrow Dread",
		"audio_cue": "actor_spirit_hurt",
		"caption": "A chilling barrow-wail tests every companion's resolve!",
	},
	"heavy_volley": {
		"base_drop": 16000,
		"label": "Sustained Arrow Volley",
		"audio_cue": "wpn_ranged_release",
		"caption": "Dark arrows hail down across the ridge!",
	},
}

const MORALE_RESTORE_DEFS := {
	"war_banner_proximity": {
		"base_gain": 14000,
		"label": "War-Banner Proximity",
		"audio_cue": "ui_notice_chime",
		"caption": "The crimson-and-gold war-banner snaps overhead, steadying every eye.",
	},
	"rally_horn": {
		"base_gain": 28000,
		"label": "Captain's Rally Horn",
		"audio_cue": "cheer",
		"caption": "A brass rally blast lifts the retinue back into iron order!",
	},
	"friar_chant": {
		"base_gain": 22000,
		"label": "Brother Oswin's Vesper Chant",
		"audio_cue": "spell_sanctity_cast",
		"caption": "Brother Oswin raises a steady vesper chant against the dark.",
	},
	"blood_oath_aura": {
		"base_gain": 18000,
		"label": "Sworn Blood-Oath Aura",
		"audio_cue": "ui_level_unlock",
		"caption": "Blood-sworn companions step shoulder-to-shoulder; fear falters!",
	},
	"campfire_rest": {
		"base_gain": 25000,
		"label": "Watch-Fire Rest",
		"audio_cue": "fire_hearth",
		"caption": "Crackling embers and warm mugs restore the company's spirit.",
	},
}

var world_seed: int = 20261213
var day: int = 1
var tick: int = 0
var next_seq: int = 1
var player_slots: PlayerSlots = null

# Strictly per-slot isolated state dictionaries (keyed by String(slot) for canonical JSON safety).
var slot_retinues: Dictionary = {}

# Runtime-only optional UI CaptionStrip bindings (NOT serialized; strictly per-slot isolated).
var _bound_caption_strips: Dictionary = {}


func _init(p_world_seed: int = 20261213, p_player_slots: PlayerSlots = null) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_world_seed
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _init:639")
	player_slots = p_player_slots
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _init:640")
	if player_slots != null:
		sync_player_slots(player_slots)


## Synchronizes active slots from a `PlayerSlots` table without touching existing slot ledgers.
func sync_player_slots(p_slots: PlayerSlots = null) -> void:
	var zzt := Time.get_ticks_usec()
	if p_slots != null:
		player_slots = p_slots
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd sync_player_slots:648")
	if player_slots == null:
		return
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd sync_player_slots:650")
	for row_v: Variant in player_slots.players():
		if row_v is Dictionary:
			var row: Dictionary = row_v
			var s := int(row.get("slot", 0))
			var pid := int(row.get("person", 0))
			if not slot_retinues.has(str(s)):
				register_slot(s, pid)


## Registers an isolated retinue for `slot` with all 6 canonical medieval companions.
func register_slot(slot: int, person_id: int = 0, prefs: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sk := str(maxi(0, slot))
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd register_slot:662")
	if slot_retinues.has(sk):
		if person_id > 0:
			(slot_retinues[sk] as Dictionary)["person_id"] = person_id
		if not prefs.is_empty():
			set_slot_prefs(slot, prefs)
		return (slot_retinues[sk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd register_slot:669")
	var companions: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd register_slot:670")
	for arch_id: String in ARCHETYPE_ORDER:
		var def: Dictionary = ARCHETYPE_DEFS[arch_id]
		var axes: Dictionary = def["axes"]
		companions[arch_id] = {
			"archetype_id": arch_id,
			"display_name": String(def["display_name"]),
			"title": String(def["title"]),
			"temperament": String(def["temperament"]),
			"role_emblem": String(def["role_emblem"]),
			"axes": {
				"lawfulness": int(axes["lawfulness"]),
				"mercy": int(axes["mercy"]),
				"greed": int(axes["greed"]),
				"courage": int(axes["courage"]),
			},
			"approval": 0,
			"loyalty_tier": "hired_hand",
			"active": true,
			"downed": false,
			"confrontation_count": 0,
			"quest_unlocked": false,
			"quest_id": String(def["quest_id"]),
			"quest_title": String(def["quest_title"]),
			"perk_unlocked": false,
			"perk_empowered": false,
			"perk_id": String(def["perk_id"]),
			"perk_label": String(def["perk_label"]),
			"last_stand_immune": false,
			"resolve_state": "steady",
			"deeds_witnessed": 0,
		}

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd register_slot:702")
	var pairs: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd register_slot:703")
	for pr: Dictionary in FRICTION_PAIRS:
		var pid_s := String(pr["pair_id"])
		pairs[pid_s] = {
			"pair_id": pid_s,
			"comp_a": String(pr["comp_a"]),
			"comp_b": String(pr["comp_b"]),
			"rapport": int(pr["initial_rapport"]),
			"friction_active": int(pr["initial_rapport"]) < 0,
			"reconciled": false,
			"banter_count": 0,
		}

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd register_slot:715")
	var slot_state := {
		"slot": maxi(0, slot),
		"person_id": person_id if person_id > 0 else (1000 + maxi(0, slot)),
		"colour_blind_mode": String(prefs.get("colour_blind_cues", "shapes")),
		"subtitles_enabled": bool(prefs.get("subtitles", true)),
		"active_formation": "shield_wall",
		"war_banner_near": true,
		"morale_milli": MORALE_DEFAULT,
		"morale_state": _classify_morale_state(MORALE_DEFAULT),
		"companions": companions,
		"pair_rapport": pairs,
		"deed_history": [],
		"captions": [],
		"audio_queue": [],
		"campfire_count": 0,
	}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd register_slot:731")
	slot_retinues[sk] = slot_state
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd register_slot:732")
	_recompute_companion_resolve_states(slot_state)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd register_slot:733")
	return slot_state.duplicate(true)


func _ensure_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sk := str(maxi(0, slot))
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _ensure_slot:738")
	if not slot_retinues.has(sk):
		var pid := 0
		if player_slots != null:
			pid = player_slots.person_of(maxi(0, slot))
		register_slot(maxi(0, slot), pid)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _ensure_slot:743")
	return slot_retinues[sk] as Dictionary


func set_slot_prefs(slot: int, prefs: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_slot_prefs:748")
	if prefs.has("colour_blind_cues"):
		st["colour_blind_mode"] = String(prefs["colour_blind_cues"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_slot_prefs:750")
	if prefs.has("subtitles"):
		st["subtitles_enabled"] = bool(prefs["subtitles"])


## Attaches an optional live `CaptionStrip` Control strictly to `slot` (ZERO cross-slot bleed).
func attach_caption_strip(slot: int, strip: CaptionStrip) -> void:
	var zzt := Time.get_ticks_usec()
	var s := maxi(0, slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd attach_caption_strip:757")
	if strip == null:
		_bound_caption_strips.erase(s)
		return
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd attach_caption_strip:760")
	strip.player_slot = s
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd attach_caption_strip:761")
	_bound_caption_strips[s] = strip


func detach_caption_strip(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_bound_caption_strips.erase(maxi(0, slot))


# ------------------------------------------------------------------ Loyalty & Approval FSM

static func _classify_loyalty_tier(approval: int, prior_tier: String, confrontation_count: int) -> String:
	var zzt := Time.get_ticks_usec()
	if prior_tier == "deserted":
		return "deserted"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_loyalty_tier:773")
	if approval <= DESERTED_THRESHOLD:
		return "deserted"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_loyalty_tier:775")
	if approval <= CONFRONTS_THRESHOLD:
		return "confronts_player"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_loyalty_tier:777")
	if approval < DISILLUSIONED_THRESHOLD:
		if prior_tier == "confronts_player" and confrontation_count >= 2:
			return "deserted"
		return "disillusioned"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_loyalty_tier:781")
	if approval >= BLOOD_OATH_THRESHOLD:
		return "blood_oath"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_loyalty_tier:783")
	if approval >= SWORN_SHIELD_THRESHOLD:
		return "sworn_shield"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_loyalty_tier:785")
	if approval >= TRUSTED_THRESHOLD:
		return "trusted_companion"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_loyalty_tier:787")
	return "hired_hand"


static func _classify_morale_state(morale_milli: int) -> String:
	var zzt := Time.get_ticks_usec()
	if morale_milli >= MORALE_STEADY_MIN:
		return "steady"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_morale_state:793")
	if morale_milli >= MORALE_SHAKEN_MIN:
		return "shaken"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_morale_state:795")
	if morale_milli >= MORALE_WAVERING_MIN:
		return "wavering"
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _classify_morale_state:797")
	return "routed"


## Applies a player deed to every active companion in `slot`'s retinue, returning deterministic shifts.
func apply_player_deed(slot: int, deed_id: String, intensity_milli: int = 1000) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not DEED_DEFS.has(deed_id):
		return {"ok": false, "error": "unknown deed: %s" % deed_id}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:804")
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:805")
	var deed: Dictionary = DEED_DEFS[deed_id]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:806")
	var scale := clampi(intensity_milli, 250, 2500)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:807")
	tick += 1

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:809")
	var comps: Dictionary = st["companions"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:810")
	var reactions: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:811")
	var tier_transitions: Array[Dictionary] = []

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:813")
	for arch_id: String in ARCHETYPE_ORDER:
		var c: Dictionary = comps[arch_id]
		if not bool(c["active"]):
			continue
		var axes: Dictionary = c["axes"]
		var dot: int = (
			int(deed["lawfulness"]) * int(axes["lawfulness"])
			+ int(deed["mercy"]) * int(axes["mercy"])
			+ int(deed["greed"]) * int(axes["greed"])
			+ int(deed["courage"]) * int(axes["courage"])
		)
		# Pure $i64 integer scaling: dot in [-4e6..+4e6] / 12000 -> [-333..+333]
		var axis_delta: int = int(dot / 12000)
		var raw_delta: int = int(deed["base"]) + axis_delta
		var scaled_delta: int = int((raw_delta * scale) / MILLI)

		var old_app: int = int(c["approval"])
		var new_app: int = clampi(old_app + scaled_delta, APPROVAL_MIN, APPROVAL_MAX)
		var old_tier: String = String(c["loyalty_tier"])
		var conf_count: int = int(c["confrontation_count"])

		# Additional negative betrayal while already confronting drives desertion!
		var new_tier: String
		if old_tier == "confronts_player" and scaled_delta <= -60:
			conf_count += 1
			new_tier = "deserted"
		else:
			new_tier = _classify_loyalty_tier(new_app, old_tier, conf_count)
			if new_tier == "confronts_player" and old_tier != "confronts_player":
				conf_count += 1

		c["approval"] = new_app
		c["loyalty_tier"] = new_tier
		c["confrontation_count"] = conf_count
		c["deeds_witnessed"] = int(c["deeds_witnessed"]) + 1
		_apply_tier_unlocks(c)

		reactions[arch_id] = {
			"archetype_id": arch_id,
			"display_name": String(c["display_name"]),
			"delta": scaled_delta,
			"approval_before": old_app,
			"approval_after": new_app,
			"tier_before": old_tier,
			"tier_after": new_tier,
		}

		if new_tier != old_tier:
			var tr := {
				"archetype_id": arch_id,
				"display_name": String(c["display_name"]),
				"from_tier": old_tier,
				"to_tier": new_tier,
				"approval": new_app,
			}
			tier_transitions.append(tr)
			_emit_tier_transition_feedback(slot, st, arch_id, new_tier)

	# Record deed + emit deed audio & caption
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:872")
	var deed_rec := {
		"seq": _alloc_seq(),
		"day": day,
		"tick": tick,
		"deed_id": deed_id,
		"label": String(deed["label"]),
		"intensity_milli": scale,
		"transitions": tier_transitions.size(),
	}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:881")
	var hist: Array = st["deed_history"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:882")
	hist.append(deed_rec)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:883")
	if hist.size() > MAX_HISTORY_PER_SLOT:
		hist.remove_at(0)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:886")
	var deed_cue := String(deed["audio_cue"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:887")
	_push_audio(st, deed_cue, "sfx", "deed:" + deed_id)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:888")
	_push_caption(slot, st, deed_cue, String(deed["caption"]), "Retinue Watch", false)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:890")
	if deed_id == "shared_campfire_feast":
		st["campfire_count"] = int(st["campfire_count"]) + 1
		restore_morale(slot, "campfire_rest")

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:894")
	_recompute_companion_resolve_states(st)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_player_deed:896")
	return {
		"ok": true,
		"slot": maxi(0, slot),
		"deed_id": deed_id,
		"reactions": reactions,
		"transitions": tier_transitions,
		"audio_cue": deed_cue,
	}


func _apply_tier_unlocks(c: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var tier := String(c["loyalty_tier"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _apply_tier_unlocks:908")
	if tier == "deserted":
		c["active"] = false
		c["perk_unlocked"] = false
		c["perk_empowered"] = false
		c["last_stand_immune"] = false
		return
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _apply_tier_unlocks:914")
	c["active"] = true
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _apply_tier_unlocks:915")
	if tier == "sworn_shield":
		c["quest_unlocked"] = true
		c["perk_unlocked"] = true
		c["perk_empowered"] = false
		c["last_stand_immune"] = false
	elif tier == "blood_oath":
		c["quest_unlocked"] = true
		c["perk_unlocked"] = true
		c["perk_empowered"] = true
		c["last_stand_immune"] = true
	else:
		c["perk_unlocked"] = false
		c["perk_empowered"] = false
		c["last_stand_immune"] = false


func _emit_tier_transition_feedback(slot: int, st: Dictionary, arch_id: String, new_tier: String) -> void:
	var zzt := Time.get_ticks_usec()
	var def: Dictionary = ARCHETYPE_DEFS[arch_id]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _emit_tier_transition_feedback:933")
	var cname := String(def["display_name"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _emit_tier_transition_feedback:934")
	match new_tier:
		"trusted_companion":
			_push_audio(st, "ui_notice_chime", "ui", "tier:trusted:" + arch_id)
			_push_caption(slot, st, "ui_notice_chime", "%s now trusts your command at the watch-fire." % cname, cname, true)
		"sworn_shield":
			_push_audio(st, "ui_level_unlock", "ui", "tier:sworn_shield:" + arch_id)
			_push_caption(slot, st, "ui_level_unlock", "Personal Quest Unlocked: %s — %s." % [String(def["quest_title"]), String(def["perk_label"])], cname, true)
		"blood_oath":
			_push_audio(st, "ui_level_unlock", "ui", "tier:blood_oath:" + arch_id)
			_push_audio(st, String(def["voice_cue"]), "voice", "oath:" + arch_id)
			_push_caption(slot, st, String(def["voice_cue"]), String(def["oath_line"]), cname, true)
		"disillusioned":
			_push_audio(st, "groan", "voice", "tier:disillusioned:" + arch_id)
			_push_caption(slot, st, "groan", "%s watches the fire in bitter silence (Disillusioned)." % cname, cname, true)
		"confronts_player":
			_push_audio(st, "groan", "voice", "tier:confronts:" + arch_id)
			_push_caption(slot, st, "groan", String(def["confront_line"]), cname, true)
		"deserted":
			_push_audio(st, "door_close", "sfx", "tier:deserted:" + arch_id)
			_push_caption(slot, st, "door_close", "%s slings their pack and deserts the retinue under cover of dusk!" % cname, cname, true)


## Allows a player to atone & reconcile directly with a `confronts_player` companion before they desert.
func resolve_confrontation(slot: int, arch_id: String, offer_atonement: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd resolve_confrontation:959")
	var comps: Dictionary = st["companions"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd resolve_confrontation:960")
	if not comps.has(arch_id):
		return {"ok": false, "error": "unknown companion: %s" % arch_id}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd resolve_confrontation:962")
	var c: Dictionary = comps[arch_id]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd resolve_confrontation:963")
	if String(c["loyalty_tier"]) != "confronts_player":
		return {"ok": false, "error": "companion is not confronting player", "tier": String(c["loyalty_tier"])}

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd resolve_confrontation:966")
	var def: Dictionary = ARCHETYPE_DEFS[arch_id]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd resolve_confrontation:967")
	var cname := String(def["display_name"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd resolve_confrontation:968")
	if offer_atonement:
		c["approval"] = maxi(int(c["approval"]) + 320, -260)
		c["loyalty_tier"] = "hired_hand"
		_apply_tier_unlocks(c)
		_push_audio(st, "mug_set", "sfx", "atonement:" + arch_id)
		_push_caption(slot, st, "mug_set", "Very well, Captain — keep your word from tonight onward, and I stay.", cname, true)
	else:
		c["approval"] = DESERTED_THRESHOLD - 50
		c["loyalty_tier"] = "deserted"
		_apply_tier_unlocks(c)
		_push_audio(st, "door_close", "sfx", "deserted:" + arch_id)
		_push_caption(slot, st, "door_close", "Then we are finished. Keep your silver — I walk alone.", cname, true)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd resolve_confrontation:980")
	_recompute_companion_resolve_states(st)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd resolve_confrontation:981")
	return {
		"ok": true,
		"archetype_id": arch_id,
		"loyalty_tier": String(c["loyalty_tier"]),
		"approval": int(c["approval"]),
		"active": bool(c["active"]),
	}


# ------------------------------------------------------------------ Campfire Banter & Friction Reconciliation

## Triggers deterministic campfire banter (e.g. Friar vs Poacher) for `slot`.
func trigger_campfire_banter(slot: int, pair_id: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:995")
	var comps: Dictionary = st["companions"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:996")
	var pairs: Dictionary = st["pair_rapport"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:997")
	tick += 1

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:999")
	var chosen_def: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1000")
	if pair_id != "":
		for pd: Dictionary in FRICTION_PAIRS:
			if String(pd["pair_id"]) == pair_id:
				chosen_def = pd
				break
	else:
		var candidates: Array[Dictionary] = []
		for pd: Dictionary in FRICTION_PAIRS:
			var ca: Dictionary = comps[String(pd["comp_a"])]
			var cb: Dictionary = comps[String(pd["comp_b"])]
			if bool(ca["active"]) and bool(cb["active"]):
				candidates.append(pd)
		if candidates.is_empty():
			return {"ok": false, "error": "no active companion pairs"}
		var idx := RealmRng.draw_int_range(
			world_seed,
			int(st["person_id"]),
			RealmRng.STREAM_PPL_OPINION,
			RealmRng.hash_string("campfire_banter:%d" % tick),
			int(st["campfire_count"]),
			0,
			candidates.size() - 1
		)
		chosen_def = candidates[idx]

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1025")
	if chosen_def.is_empty():
		return {"ok": false, "error": "unknown friction pair: %s" % pair_id}

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1028")
	var pid_s := String(chosen_def["pair_id"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1029")
	var pstate: Dictionary = pairs[pid_s]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1030")
	pstate["banter_count"] = int(pstate["banter_count"]) + 1

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1032")
	var lines: Array = chosen_def["reconcile_lines"] if bool(pstate["reconciled"]) else chosen_def["banter_lines"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1033")
	var cue := String(chosen_def["audio_cue"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1034")
	_push_audio(st, cue, "voice", "banter:" + pid_s)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1035")
	_push_audio(st, "fire_hearth", "loop", "campfire:hearth")

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1037")
	var emitted: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1038")
	for line_d: Dictionary in lines:
		var sp_id := String(line_d["speaker"])
		var sp_name := String((ARCHETYPE_DEFS[sp_id] as Dictionary)["display_name"])
		var text := String(line_d["text"])
		var cap := _push_caption(slot, st, cue, text, sp_name, true)
		emitted.append(cap)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd trigger_campfire_banter:1045")
	return {
		"ok": true,
		"slot": maxi(0, slot),
		"pair_id": pid_s,
		"topic": String(chosen_def["friction_topic"]),
		"rapport": int(pstate["rapport"]),
		"friction_active": bool(pstate["friction_active"]),
		"reconciled": bool(pstate["reconciled"]),
		"lines": emitted,
		"audio_cue": cue,
	}


## Reconciles companion-to-companion friction around the campfire, lifting pair rapport & party morale.
func reconcile_campfire_friction(slot: int, pair_id: String, approach: String = "shared_cup") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1061")
	var pairs: Dictionary = st["pair_rapport"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1062")
	if not pairs.has(pair_id):
		return {"ok": false, "error": "unknown pair: %s" % pair_id}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1064")
	var pstate: Dictionary = pairs[pair_id]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1065")
	var pdef: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1066")
	for pd: Dictionary in FRICTION_PAIRS:
		if String(pd["pair_id"]) == pair_id:
			pdef = pd
			break

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1071")
	var comp_a: Dictionary = (st["companions"] as Dictionary)[String(pstate["comp_a"])]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1072")
	var comp_b: Dictionary = (st["companions"] as Dictionary)[String(pstate["comp_b"])]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1073")
	if not (bool(comp_a["active"]) and bool(comp_b["active"])):
		return {"ok": false, "error": "both companions must be active to reconcile"}

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1076")
	var rapport_gain := 380
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1077")
	var app_a_gain := 85
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1078")
	var app_b_gain := 85
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1079")
	var morale_gain := 8000
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1080")
	match approach:
		"side_with_first":
			rapport_gain = 120
			app_a_gain = 130
			app_b_gain = -40
			morale_gain = 3000
		"side_with_second":
			rapport_gain = 120
			app_a_gain = -40
			app_b_gain = 130
			morale_gain = 3000
		"stern_order":
			rapport_gain = 220
			app_a_gain = 35
			app_b_gain = 35
			morale_gain = 5500
		_:
			# shared_cup — warm balanced campfire mediation
			rapport_gain = 380
			app_a_gain = 85
			app_b_gain = 85
			morale_gain = 8000

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1103")
	pstate["rapport"] = clampi(int(pstate["rapport"]) + rapport_gain, -1000, 1000)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1104")
	pstate["friction_active"] = int(pstate["rapport"]) < 0
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1105")
	pstate["reconciled"] = int(pstate["rapport"]) >= 0

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1107")
	for pair_item: Array in [[comp_a, app_a_gain], [comp_b, app_b_gain]]:
		var c: Dictionary = pair_item[0]
		var g: int = int(pair_item[1])
		var old_tier := String(c["loyalty_tier"])
		c["approval"] = clampi(int(c["approval"]) + g, APPROVAL_MIN, APPROVAL_MAX)
		c["loyalty_tier"] = _classify_loyalty_tier(int(c["approval"]), old_tier, int(c["confrontation_count"]))
		_apply_tier_unlocks(c)
		if String(c["loyalty_tier"]) != old_tier:
			_emit_tier_transition_feedback(slot, st, String(c["archetype_id"]), String(c["loyalty_tier"]))

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1117")
	st["morale_milli"] = clampi(int(st["morale_milli"]) + morale_gain, MORALE_MIN, MORALE_MAX)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1118")
	st["morale_state"] = _classify_morale_state(int(st["morale_milli"]))
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1119")
	st["campfire_count"] = int(st["campfire_count"]) + 1
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1120")
	_recompute_companion_resolve_states(st)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1122")
	var rec_cue := String(pdef["reconcile_cue"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1123")
	_push_audio(st, rec_cue, "sfx", "reconcile:" + pair_id)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1124")
	var emitted: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1125")
	for line_d: Dictionary in (pdef["reconcile_lines"] as Array):
		var sp_id := String(line_d["speaker"])
		var sp_name := String((ARCHETYPE_DEFS[sp_id] as Dictionary)["display_name"])
		emitted.append(_push_caption(slot, st, rec_cue, String(line_d["text"]), sp_name, true))

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd reconcile_campfire_friction:1130")
	return {
		"ok": true,
		"slot": maxi(0, slot),
		"pair_id": pair_id,
		"approach": approach,
		"rapport": int(pstate["rapport"]),
		"friction_active": bool(pstate["friction_active"]),
		"reconciled": bool(pstate["reconciled"]),
		"morale_milli": int(st["morale_milli"]),
		"lines": emitted,
		"audio_cue": rec_cue,
	}


# ------------------------------------------------------------------ Tactical Formations & Battle-Morale Engine

## Switches `slot`'s active tactical party formation and emits verified SFX + tactical callout.
func set_formation(slot: int, formation_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not FORMATION_DEFS.has(formation_id):
		return {"ok": false, "error": "unknown formation: %s" % formation_id}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1150")
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1151")
	var fdef: Dictionary = FORMATION_DEFS[formation_id]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1152")
	st["active_formation"] = formation_id
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1153")
	tick += 1

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1155")
	var cue := String(fdef["audio_cue"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1156")
	_push_audio(st, cue, "sfx", "formation:" + formation_id)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1157")
	_push_caption(slot, st, cue, String(fdef["callout"]), "Formation Order (%s)" % String(fdef["display_name"]), true)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1159")
	var tactics := compute_formation_tactics(slot, formation_id)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1160")
	tactics["ok"] = true
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1161")
	tactics["audio_cue"] = cue
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_formation:1162")
	return tactics


## Computes deterministic `$i64` milli-unit tactical combat & defence modifiers for `slot`
## combining formation baseline, unlocked companion perks, morale state, and banner proximity.
func compute_formation_tactics(slot: int, formation_override: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1169")
	var fid := formation_override if (formation_override != "" and FORMATION_DEFS.has(formation_override)) else String(st["active_formation"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1170")
	var fdef: Dictionary = FORMATION_DEFS[fid]

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1172")
	var frontal: int = MILLI + int(fdef["frontal_defence_milli"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1173")
	var flank_vuln: int = MILLI + int(fdef["flank_vulnerability_milli"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1174")
	var missile_evade: int = MILLI + int(fdef["missile_evasion_milli"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1175")
	var healer_cover: int = MILLI + int(fdef["healer_cover_milli"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1176")
	var charge_shock: int = MILLI + int(fdef["charge_shock_milli"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1177")
	var march_speed: int = int(fdef["march_speed_milli"])

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1179")
	var active_perks: Array[String] = []
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1180")
	var blood_oath_count := 0
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1181")
	var active_count := 0
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1182")
	var comps: Dictionary = st["companions"]

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1184")
	for arch_id: String in ARCHETYPE_ORDER:
		var c: Dictionary = comps[arch_id]
		if not bool(c["active"]) or bool(c["downed"]):
			continue
		active_count += 1
		if String(c["loyalty_tier"]) == "blood_oath":
			blood_oath_count += 1
		if bool(c["perk_unlocked"]):
			active_perks.append(String(c["perk_id"]))
			var mult_milli := 1250 if bool(c["perk_empowered"]) else 1000
			var bonuses: Dictionary = (ARCHETYPE_DEFS[arch_id] as Dictionary)["perk_bonuses"]
			frontal += int((int(bonuses["frontal_defence_milli"]) * mult_milli) / MILLI)
			flank_vuln += int((int(bonuses["flank_vulnerability_milli"]) * mult_milli) / MILLI)
			missile_evade += int((int(bonuses["missile_evasion_milli"]) * mult_milli) / MILLI)
			healer_cover += int((int(bonuses["healer_cover_milli"]) * mult_milli) / MILLI)
			charge_shock += int((int(bonuses["charge_shock_milli"]) * mult_milli) / MILLI)

	# Morale penalty / bonus scaling
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1202")
	var m_state := String(st["morale_state"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1203")
	if m_state == "shaken":
		frontal -= 80
		charge_shock -= 100
	elif m_state == "wavering":
		frontal -= 180
		charge_shock -= 220
		flank_vuln += 120
	elif m_state == "routed":
		if blood_oath_count > 0:
			# Blood-Oath last stand bolsters the remaining sworn shields!
			frontal += 250
			charge_shock -= 100
		else:
			frontal -= 350
			charge_shock -= 400
			flank_vuln += 280

	# Clamped positive tactical multipliers in milli-units
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1221")
	frontal = clampi(frontal, 250, 2600)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1222")
	flank_vuln = clampi(flank_vuln, 200, 2400)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1223")
	missile_evade = clampi(missile_evade, 250, 2500)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1224")
	healer_cover = clampi(healer_cover, 250, 2600)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1225")
	charge_shock = clampi(charge_shock, 250, 2600)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1227")
	var emb_id := String(fdef["role_emblem"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1228")
	var emb_def: Dictionary = ROLE_EMBLEMS[emb_id]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd compute_formation_tactics:1229")
	return {
		"slot": maxi(0, slot),
		"formation_id": fid,
		"display_name": String(fdef["display_name"]),
		"short_code": String(fdef["short_code"]),
		"role_emblem": emb_id,
		"emblem_badge": String(emb_def["badge_token"]),
		"frontal_defence_milli": frontal,
		"flank_vulnerability_milli": flank_vuln,
		"missile_evasion_milli": missile_evade,
		"healer_cover_milli": healer_cover,
		"charge_shock_milli": charge_shock,
		"march_speed_milli": march_speed,
		"morale_milli": int(st["morale_milli"]),
		"morale_state": m_state,
		"active_companions": active_count,
		"blood_oath_count": blood_oath_count,
		"active_perks": active_perks,
	}


func set_war_banner_proximity(slot: int, near_banner: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd set_war_banner_proximity:1252")
	st["war_banner_near"] = near_banner


## Applies a battle morale shock (`ally_downed`, `flank_ambush`, `night_starvation`,
## `undead_terror`, `heavy_volley`) scaled by formation vulnerabilities & companion perks.
func apply_morale_shock(slot: int, shock_kind: String, severity_milli: int = 1000) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not MORALE_SHOCK_DEFS.has(shock_kind):
		return {"ok": false, "error": "unknown morale shock: %s" % shock_kind}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1260")
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1261")
	var sdef: Dictionary = MORALE_SHOCK_DEFS[shock_kind]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1262")
	var sev := clampi(severity_milli, 250, 3000)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1263")
	var tactics := compute_formation_tactics(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1264")
	tick += 1

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1266")
	var drop: int = int((int(sdef["base_drop"]) * sev) / MILLI)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1267")
	var comps: Dictionary = st["companions"]

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1269")
	if shock_kind == "flank_ambush":
		drop = int((drop * int(tactics["flank_vulnerability_milli"])) / MILLI)
	elif shock_kind == "heavy_volley":
		var mitigate := clampi(2000 - int(tactics["missile_evasion_milli"]), 400, 1600)
		drop = int((drop * mitigate) / MILLI)
	elif shock_kind == "undead_terror":
		var friar: Dictionary = comps["wandering_friar"]
		if bool(friar["active"]) and not bool(friar["downed"]):
			drop = int((drop * (500 if bool(friar["perk_unlocked"]) else 750)) / MILLI)
	elif shock_kind == "ally_downed":
		var chir: Dictionary = comps["hedge_chirurgeon"]
		if bool(chir["active"]) and not bool(chir["downed"]) and bool(chir["perk_unlocked"]):
			drop = int((drop * 650) / MILLI)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1283")
	if bool(st["war_banner_near"]):
		drop = int((drop * 880) / MILLI)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1286")
	var before_m := int(st["morale_milli"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1287")
	var after_m := clampi(before_m - drop, MORALE_MIN, MORALE_MAX)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1288")
	var before_s := String(st["morale_state"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1289")
	var after_s := _classify_morale_state(after_m)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1290")
	st["morale_milli"] = after_m
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1291")
	st["morale_state"] = after_s

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1293")
	var last_stand_heroes := _recompute_companion_resolve_states(st)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1295")
	var cue := String(sdef["audio_cue"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1296")
	_push_audio(st, cue, "sfx", "morale_shock:" + shock_kind)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1297")
	_push_caption(slot, st, cue, String(sdef["caption"]), "Battle Morale", false)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1299")
	if after_s == "routed" and not last_stand_heroes.is_empty():
		for hero_id: String in last_stand_heroes:
			var hdef: Dictionary = ARCHETYPE_DEFS[hero_id]
			_push_audio(st, String(hdef["voice_cue"]), "voice", "last_stand:" + hero_id)
			_push_caption(slot, st, String(hdef["voice_cue"]), String(hdef["last_stand_line"]), String(hdef["display_name"]), true)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd apply_morale_shock:1305")
	return {
		"ok": true,
		"slot": maxi(0, slot),
		"shock_kind": shock_kind,
		"drop_milli": drop,
		"morale_before": before_m,
		"morale_after": after_m,
		"state_before": before_s,
		"state_after": after_s,
		"unbreakable_last_stand_companions": last_stand_heroes,
		"audio_cue": cue,
	}


## Restores battle morale via `war_banner_proximity`, `rally_horn`, `friar_chant`,
## `blood_oath_aura`, or `campfire_rest`.
func restore_morale(slot: int, source_kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not MORALE_RESTORE_DEFS.has(source_kind):
		return {"ok": false, "error": "unknown morale restore source: %s" % source_kind}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1324")
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1325")
	var rdef: Dictionary = MORALE_RESTORE_DEFS[source_kind]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1326")
	var gain: int = int(rdef["base_gain"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1327")
	var comps: Dictionary = st["companions"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1328")
	tick += 1

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1330")
	if source_kind == "friar_chant":
		var friar: Dictionary = comps["wandering_friar"]
		if bool(friar["active"]) and not bool(friar["downed"]):
			gain += 6000 if bool(friar["perk_unlocked"]) else 3000
	elif source_kind == "blood_oath_aura":
		var bo_cnt := 0
		for arch_id: String in ARCHETYPE_ORDER:
			var c: Dictionary = comps[arch_id]
			if bool(c["active"]) and String(c["loyalty_tier"]) == "blood_oath":
				bo_cnt += 1
		gain = clampi(bo_cnt * int(rdef["base_gain"]), 6000, 45000)
	elif source_kind == "war_banner_proximity":
		st["war_banner_near"] = true

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1344")
	var before_m := int(st["morale_milli"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1345")
	var after_m := clampi(before_m + gain, MORALE_MIN, MORALE_MAX)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1346")
	var before_s := String(st["morale_state"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1347")
	var after_s := _classify_morale_state(after_m)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1348")
	st["morale_milli"] = after_m
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1349")
	st["morale_state"] = after_s
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1350")
	_recompute_companion_resolve_states(st)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1352")
	var cue := String(rdef["audio_cue"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1353")
	_push_audio(st, cue, "sfx", "morale_restore:" + source_kind)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1354")
	_push_caption(slot, st, cue, String(rdef["caption"]), String(rdef["label"]), true)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd restore_morale:1356")
	return {
		"ok": true,
		"slot": maxi(0, slot),
		"source_kind": source_kind,
		"gain_milli": after_m - before_m,
		"morale_before": before_m,
		"morale_after": after_m,
		"state_before": before_s,
		"state_after": after_s,
		"audio_cue": cue,
	}


func _recompute_companion_resolve_states(st: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var m_state := String(st["morale_state"])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _recompute_companion_resolve_states:1371")
	var comps: Dictionary = st["companions"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _recompute_companion_resolve_states:1372")
	var last_stand: Array[String] = []
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _recompute_companion_resolve_states:1373")
	for arch_id: String in ARCHETYPE_ORDER:
		var c: Dictionary = comps[arch_id]
		if not bool(c["active"]):
			c["resolve_state"] = "deserted"
			continue
		if m_state == "routed" and bool(c["last_stand_immune"]):
			c["resolve_state"] = "unbreakable_last_stand"
			last_stand.append(arch_id)
		else:
			c["resolve_state"] = m_state
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _recompute_companion_resolve_states:1383")
	return last_stand


# ------------------------------------------------------------------ Audio Cue & Isolated CaptionStrip Pipeline

func _alloc_seq() -> int:
	var zzt := Time.get_ticks_usec()
	var s := next_seq
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _alloc_seq:1390")
	next_seq += 1
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _alloc_seq:1391")
	return s


func _push_audio(st: Dictionary, cue_name: String, bus_tag: String, reason: String) -> void:
	var zzt := Time.get_ticks_usec()
	var q: Array = st["audio_queue"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _push_audio:1396")
	q.append({
		"seq": _alloc_seq(),
		"slot": int(st["slot"]),
		"cue_name": cue_name,
		"bus": bus_tag,
		"reason": reason,
	})
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _push_audio:1403")
	if q.size() > MAX_AUDIO_QUEUE_PER_SLOT:
		q.remove_at(0)


func _push_caption(slot: int, st: Dictionary, cue_name: String, raw_text: String, speaker: String, is_dialogue: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := maxi(0, slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _push_caption:1409")
	var formatted := "%s: %s" % [speaker, raw_text] if speaker != "" else raw_text
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _push_caption:1410")
	var rec := {
		"seq": _alloc_seq(),
		"slot": s,
		"cue_name": cue_name,
		"speaker": speaker,
		"raw_text": raw_text,
		"display_text": formatted,
		"is_dialogue": is_dialogue,
	}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _push_caption:1419")
	var caps: Array = st["captions"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _push_caption:1420")
	caps.append(rec)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _push_caption:1421")
	if caps.size() > MAX_CAPTIONS_PER_SLOT:
		caps.remove_at(0)

	# Forward strictly to this slot's bound CaptionStrip (if any; ZERO cross-slot leak).
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _push_caption:1425")
	if bool(st["subtitles_enabled"]) and _bound_caption_strips.has(s):
		var strip_v: Variant = _bound_caption_strips[s]
		if strip_v is CaptionStrip and is_instance_valid(strip_v):
			var strip := strip_v as CaptionStrip
			if strip.player_slot == s:
				strip.push_caption(StringName(cue_name), raw_text, SoundBank.BUS_VOICE if is_dialogue else SoundBank.BUS_SFX, speaker, is_dialogue)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _push_caption:1432")
	return rec.duplicate(true)


## Collects every unique audio cue declared across archetypes, deeds, formations, friction & morale,
## plus every cue emitted in all active slot queues.
func collect_all_audio_cues() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var seen: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1439")
	for arch_id: String in ARCHETYPE_ORDER:
		var def: Dictionary = ARCHETYPE_DEFS[arch_id]
		for k: String in ["voice_cue", "formation_cue", "perk_cue", "hurt_cue", "down_cue"]:
			seen[String(def[k])] = true
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1443")
	for did: String in DEED_ORDER:
		seen[String((DEED_DEFS[did] as Dictionary)["audio_cue"])] = true
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1445")
	for fid: String in FORMATION_ORDER:
		seen[String((FORMATION_DEFS[fid] as Dictionary)["audio_cue"])] = true
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1447")
	for pr: Dictionary in FRICTION_PAIRS:
		seen[String(pr["audio_cue"])] = true
		seen[String(pr["reconcile_cue"])] = true
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1450")
	for sk: String in MORALE_SHOCK_DEFS.keys():
		seen[String((MORALE_SHOCK_DEFS[sk] as Dictionary)["audio_cue"])] = true
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1452")
	for rk: String in MORALE_RESTORE_DEFS.keys():
		seen[String((MORALE_RESTORE_DEFS[rk] as Dictionary)["audio_cue"])] = true
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1454")
	for extra: String in ["ui_notice_chime", "ui_level_unlock", "door_close", "fire_hearth", "amb_highland", "amb_temperate"]:
		seen[extra] = true
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1456")
	for slot_key: Variant in slot_retinues.keys():
		var st: Dictionary = slot_retinues[slot_key]
		for rec: Dictionary in (st["audio_queue"] as Array):
			seen[String(rec["cue_name"])] = true

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1461")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1462")
	for k: Variant in seen.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1464")
	out.sort()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd collect_all_audio_cues:1465")
	return out


## Verifies 100% of retinue audio cues against `res://audio/sounds.json` & on-disk MP3 files.
func verify_audio_catalog(sounds_json_path: String = "res://audio/sounds.json") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var text := FileAccess.get_file_as_string(sounds_json_path)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1471")
	var parsed := JSON.new()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1472")
	var err := parsed.parse(text)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1473")
	if err != OK or not (parsed.data is Dictionary):
		return {"ok": false, "error": "failed to parse sounds.json"}

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1476")
	var catalog_by_name: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1477")
	var sounds_arr: Array = (parsed.data as Dictionary).get("sounds", [])
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1478")
	for item_v: Variant in sounds_arr:
		if item_v is Dictionary:
			var item: Dictionary = item_v
			catalog_by_name[String(item.get("name", ""))] = String(item.get("kind", "sfx"))

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1483")
	var all_cues := collect_all_audio_cues()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1484")
	var missing_json: Array[String] = []
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1485")
	var missing_disk: Array[String] = []
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1486")
	for cue: String in all_cues:
		if not catalog_by_name.has(cue):
			missing_json.append(cue)
			continue
		var kind := String(catalog_by_name[cue])
		var sub := "amb" if kind == "amb" else ("music" if kind == "music" else "sfx")
		var mp3_path := "res://audio/%s/%s.mp3" % [sub, cue]
		if not FileAccess.file_exists(mp3_path):
			if not FileAccess.file_exists("res://audio/sfx/%s.mp3" % cue):
				missing_disk.append(cue)

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd verify_audio_catalog:1497")
	return {
		"ok": missing_json.is_empty() and missing_disk.is_empty(),
		"catalog_total_assets": catalog_by_name.size(),
		"retinue_cues_checked": all_cues.size(),
		"verified_cues": all_cues,
		"missing_in_json": missing_json,
		"missing_on_disk": missing_disk,
	}


# ------------------------------------------------------------------ Read-Only Queries

func get_slot_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _ensure_slot(slot).duplicate(true)


func get_companion_state(slot: int, arch_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_companion_state:1515")
	var comps: Dictionary = st["companions"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_companion_state:1516")
	if not comps.has(arch_id):
		return {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_companion_state:1518")
	return (comps[arch_id] as Dictionary).duplicate(true)


func get_pair_rapport(slot: int, pair_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_pair_rapport:1523")
	var pairs: Dictionary = st["pair_rapport"]
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_pair_rapport:1524")
	if not pairs.has(pair_id):
		return {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_pair_rapport:1526")
	return (pairs[pair_id] as Dictionary).duplicate(true)


func get_slot_captions(slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_slot_captions:1531")
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_slot_captions:1532")
	for c: Dictionary in (st["captions"] as Array):
		out.append(c.duplicate(true))
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_slot_captions:1534")
	return out


func get_slot_audio_queue(slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var st := _ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_slot_audio_queue:1539")
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_slot_audio_queue:1540")
	for a: Dictionary in (st["audio_queue"] as Array):
		out.append(a.duplicate(true))
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_slot_audio_queue:1542")
	return out


func get_role_emblem_spec(emblem_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if ROLE_EMBLEMS.has(emblem_id):
		return (ROLE_EMBLEMS[emblem_id] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd get_role_emblem_spec:1548")
	return {}


func step_day(slot: int = -1) -> void:
	var zzt := Time.get_ticks_usec()
	day += 1
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd step_day:1553")
	tick += 1
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd step_day:1554")
	var target_keys: Array = [str(maxi(0, slot))] if slot >= 0 else slot_retinues.keys()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd step_day:1555")
	target_keys.sort()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd step_day:1556")
	for sk: Variant in target_keys:
		if not slot_retinues.has(sk):
			continue
		var st: Dictionary = slot_retinues[sk]
		# Gentle natural morale drift toward steady under banner proximity & friar presence
		var drift := 2500 if bool(st["war_banner_near"]) else 0
		var friar: Dictionary = (st["companions"] as Dictionary)["wandering_friar"]
		if bool(friar["active"]) and not bool(friar["downed"]):
			drift += 1500
		if drift > 0 and int(st["morale_milli"]) < MORALE_DEFAULT:
			st["morale_milli"] = mini(MORALE_DEFAULT, int(st["morale_milli"]) + drift)
			st["morale_state"] = _classify_morale_state(int(st["morale_milli"]))
			_recompute_companion_resolve_states(st)


# ------------------------------------------------------------------ Lossless `$i64` Persistence & Canonical Digest

func _raw_state_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s_keys := slot_retinues.keys()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _raw_state_dict:1575")
	s_keys.sort()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _raw_state_dict:1576")
	var s_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _raw_state_dict:1577")
	for sk: Variant in s_keys:
		s_out[String(sk)] = (slot_retinues[sk] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd _raw_state_dict:1579")
	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"day": day,
		"tick": tick,
		"next_seq": next_seq,
		"slot_retinues": s_out,
	}


## Exports lossless `$i64` envelope-safe Dictionary (ZERO `var_to_bytes`, ZERO `store_var`).
func export_state_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var encoded: Variant = RealmRng.encode_json_safe(_raw_state_dict(), true)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd export_state_dict:1593")
	if encoded is Dictionary:
		return encoded as Dictionary
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd export_state_dict:1595")
	return {}


## Imports state exported by `export_state_dict()`, restoring exact `$i64` values losslessly.
func import_state_dict(d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var decoded: Variant = RealmRng.decode_json_safe(d)
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1601")
	if not (decoded is Dictionary):
		return
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1603")
	var root: Dictionary = decoded as Dictionary
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1604")
	world_seed = int(root.get("world_seed", world_seed))
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1605")
	day = maxi(1, int(root.get("day", 1)))
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1606")
	tick = maxi(0, int(root.get("tick", 0)))
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1607")
	next_seq = maxi(1, int(root.get("next_seq", 1)))

	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1609")
	slot_retinues.clear()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1610")
	var raw_slots: Dictionary = root.get("slot_retinues", {})
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1611")
	var keys := raw_slots.keys()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1612")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "companion_retinue_sim.gd import_state_dict:1613")
	for sk: Variant in keys:
		if raw_slots[sk] is Dictionary:
			var st: Dictionary = (raw_slots[sk] as Dictionary).duplicate(true)
			slot_retinues[String(sk)] = st
			_recompute_companion_resolve_states(st)


## Deterministic SHA-256 hex digest over canonical `$i64` simulation state.
func state_digest() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(_raw_state_dict())
