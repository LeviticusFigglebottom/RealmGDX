"""Build a small, fully passing data/ + docs/ tree for the m4_check tests.

Tests write it into a tmp dir, then break one thing and check that the right
finding appears. Kept as a plain module (no conftest.py) so this suite never
clashes with the other tools' conftest files.
"""
import copy
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
if TOOL not in sys.path:
    sys.path.insert(0, TOOL)

M4_TYPES = ["granary", "watermill", "smithy", "market_cross", "trading_post", "tavern", "chapel",
            "grove_sanctuary", "charcoal_camp", "sawmill", "fishery", "mine_head", "bridge"]
BIOMES = ["meadow", "forest", "upland", "lake", "deep", "under"]
GOODS = ["grain", "meat_fish", "timber", "stone", "iron", "tools_weapons", "cloth", "luxury"]
QUEST_KINDS = [("relieve_shortage", "shortage"), ("clear_threat", "threat"), ("recover_caravan", "caravan_missing"),
               ("end_feud", "feud"), ("settle_debt", "debt"), ("find_missing", "missing_person")]
STREAMS = {
    "GEN_AnimalTraits": ("people.animals", ["people.trait_spread"]),
    "PPL_Schedule": ("people.schedules", ["people.schedule_jitter"]),
    "PPL_CatchUp": ("people.schedules", ["people.schedule_jitter"]),
    "ECO_Production": ("economy.shocks", ["economy.volatility"]),
    "ECO_Price": ("economy.shocks", ["economy.volatility"]),
    "ECO_Caravan": ("economy.caravans", ["economy.caravan_density"]),
    "ECO_Trade": ("economy.caravans", ["economy.caravan_density"]),
    "QST_Detect": ("quests.templates", ["quests.density"]),
    "QST_Beat": ("quests.templates", ["quests.density"]),
    "QST_Twist": ("quests.twists", ["quests.twist_rate"]),
    "QST_Moot": ("quests.clocks", ["quests.moot_enabled"]),
    "QST_Complication": ("quests.complications", ["quests.complication_rate"]),
    "QST_Callback": ("quests.callbacks", ["quests.callback_rate"]),
    "QST_Reward": ("quests.rewards", ["quests.reward_scale"]),
}


def _type(tid, role, recipe=None, sells=None, extra=None):
    t = {
        "id": tid, "group": "g", "role": role, "tags": ["t"], "setting": "both", "rollout": "M4",
        "footprint_bays": [[2, 4], [2, 4]], "storeys": [1, 1], "tall": False,
        "requires": {"tier": ["hamlet", "city"]},
        "rooms": [{"room": "workroom", "n": 1}],
        "exterior": [], "grammar": {"ops": []},
        "function": {"staff": [["worker", [1, 1]]], "hours": "shop", "player": [],
                     "npc_recipe": recipe, "sells": sells or []},
        "lite": {"at": "M4", "new_ops": [f"op_{tid}"], "deferred_ops": [], "full_at": "M8"},
    }
    t.update(extra or {})
    return t


def data_tree():
    types = [
        _type("granary", "granary"),
        _type("watermill", "mill", {"in": {"grain": 1}, "out": {"grain": 1}}),
        _type("smithy", "smithy", {"in": {"iron": 1, "timber": 0.5}, "out": {"tools_weapons": 1}}, ["tool"]),
        _type("market_cross", "market", sells=["luxury", "build"], extra={"exterior": ["price_board"]}),
        _type("trading_post", "market", sells=["food", "cloth"]),
        _type("tavern", "tavern", {"in": {"grain": 0.5, "meat_fish": 0.5}, "out": {}}, ["food"],
              extra={"rooms": [{"room": "workroom", "n": 1}, {"room": "guest_room", "n": [1, 3]}]}),
        _type("chapel", "temple"),
        _type("grove_sanctuary", "temple"),
        _type("charcoal_camp", "workshop", {"in": {"timber": 1}, "out": {"timber": 0.6}}, ["fuel"]),
        _type("sawmill", "workshop", {"in": {"timber": 1}, "out": {"timber": 1.2}}, ["build"]),
        _type("fishery", "dock", {"in": {"timber": 0.1}, "out": {"meat_fish": 1}}, ["food"]),
        _type("mine_head", "workshop", {"in": {"timber": 0.2}, "out": {"iron": 1}}, ["metal"]),
        _type("bridge", "bridge", extra={"rooms": [], "function": {"staff": [], "hours": "always", "player": []}}),
        _type("farmstead", "farmstead", {"in": {}, "out": {"grain": 1}}, ["food"], extra={"rollout": "M3", "lite": None}),
        _type("cottage", "dwelling", extra={"rollout": "M3", "lite": None, "variants": {"treehouse": {}}}),
        _type("windmill", "mill", extra={"rollout": "M8"}),
        _type("wharf", "dock", extra={"rollout": "M8"}),
    ]
    # tavern offers rent_room
    types[5]["function"]["player"] = ["rent_room"]
    matrix_biomes = {}
    sigs = {
        "meadow": ["farmstead", "watermill"], "forest": ["charcoal_camp", "sawmill"],
        "upland": ["sawmill", "mine_head"], "lake": ["fishery", "bridge", "wharf"],
        "deep": ["grove_sanctuary", "cottage:treehouse", "no_windmill"], "under": ["mine_head", "no_farmstead"],
    }
    for i, b in enumerate(BIOMES):
        boost = {s: 2 for s in sigs[b] if ":" not in s and not s.startswith("no_")}
        excluded = [s[3:] for s in sigs[b] if s.startswith("no_")]
        matrix_biomes[b] = {"milestone": "M3" if i < 3 else "M4", "boost": boost, "excluded": excluded,
                            "specials": {}, "signature_types": sigs[b]}
    matrix_biomes["late"] = {"milestone": "M8", "signature_types": ["wharf"], "boost": {}, "excluded": [], "specials": {}}
    files = {
        "structures/_index.json": {
            "tiers": ["hamlet", "village", "town", "city", "metropolis"],
            "core_roles": ["dwelling", "market", "tavern", "temple", "smithy", "granary", "workshop", "farmstead", "mill", "dock"],
            "requested_roles": ["bridge"],
            "ops_budget": {"new_ops_by_milestone": {"M4": 13}},
        },
        "structures/_vocab.json": {
            "rooms": {
                "workroom": {"slots": {"work": 1, "owner_scope": "business"}},
                "guest_room": {"slots": {"sleep": 1, "owner_scope": "renter"}},
            },
            "hours": {"shop": {"open": 8, "close": 18}, "always": {"open": 0, "close": 24}},
        },
        "structures/variation_matrix.json": {"biomes": matrix_biomes},
        "structures/types/all.json": {"types": types},
        "quests/situation_kinds.json": {"kinds": [
            {"id": sk, "ladder": "standard", "quest_kinds": [qk],
             "complications": [{"kind": QUEST_KINDS[(i + 1) % 6][1], "when": "boil"}]}
            for i, (qk, sk) in enumerate(QUEST_KINDS)]},
        "quests/clocks.json": {"ladders": [{"id": "standard", "stages": [
            {"id": "simmer", "at": 0.0, "surfaces": ["rumour.low"]},
            {"id": "boil", "at": 0.5, "surfaces": ["voxel.stage_boil"]},
            {"id": "due", "at": 1.0, "surfaces": ["event.worsen"]}]}]},
        "quests/story_templates.json": {"templates": [
            {"id": "twist_a", "applies_to": [sk for _, sk in QUEST_KINDS],
             "beats": [{"id": "hook", "trigger": "accept", "surfaces": ["dialogue"]},
                       {"id": "choice", "trigger": "proof", "surfaces": ["dialogue options"]}]}]},
        "quests/dark_templates.json": {"templates": []},
        "quests/consequences.json": {"rows": {
            "x.done": {"events": [{"kind": "SituationClosed"}], "surfaces": [{"via": "rumour"}], "chronicle": "x.done"},
            "generic.moot": {"events": [{"kind": "SituationClosed"}], "surfaces": [{"via": "rumour"}], "chronicle": "moot"},
            "x.failed": {"events": [{"kind": "Famine"}], "surfaces": [{"via": "price"}], "chronicle": "x.failed"},
        }},
        "quests/approaches.json": {"approaches": [{"id": "deliver"}, {"id": "fight"}]},
        "quests/quest_kinds_m4.json": {"milestone": "M4", "shared": {
            "reward_stream": "QST_Reward", "reward_knob": "dungeon.loot_richness; proposed quests.reward_scale"},
            "kinds": [{
                "id": qk, "situation_kind": sk, "givers": [{"filter": {}, "weight": 1}],
                "giver_draw": {"stream": "QST_Beat", "knob": "quests.density"},
                "goal": {"field": "x"}, "suggested": [{"approach": "deliver"}, {"approach": "fight"}],
                "outcomes": [{"id": "done", "consequence": "x.done"}, {"id": "moot", "consequence": "generic.moot"},
                             {"id": "failed", "consequence": "x.failed"}],
                "templates": ["twist_a"], "clock": {"ladder": "standard", "base_days": [4, 8]},
                **({"moot_showcase": {}} if qk == "recover_caravan" else {}),
            } for qk, sk in QUEST_KINDS]},
        "config/schema.json": {
            "knobs": [{"key": k} for k in sorted({kn for _, kns in STREAMS.values() for kn in kns} | {
                "economy.goods_set", "dungeon.loot_richness"})],
            "rng_streams": [{"stream": reg, "enum": [s], "knobs": kns} for s, (reg, kns) in STREAMS.items()],
        },
        "crafting/materials.json": {"materials": [
            {"id": "granite", "economy": {"good": "stone"}}, {"id": "wool", "economy": {"good": "cloth"}},
            {"id": "silver", "economy": {"good": "luxury"}}]},
        "dialogue/topics.json": {"topics": [{"id": "prices"}]},
        "themes/fantasy/structures/types.json": {"types": {t["id"]: {"name": t["id"]} for t in types}},
        "themes/fantasy/quests/text_kinds.json": {
            "quest_kinds": {qk: {"offer": {"duty": [f"o{i}" for i in range(4)]}, "thanks": ["t1", "t2"],
                                 "moot": ["m1", "m2"]} for qk, _ in QUEST_KINDS},
            "kinds": {sk: {"rumour": {"low": ["r1", "r2"]}, "bark": ["b1"]} for _, sk in QUEST_KINDS},
        },
        "themes/fantasy/quests/text_templates.json": {"templates": {"twist_a": {}}},
        "themes/fantasy/quests/text_consequences.json": {"lines": {"x.done": [], "moot": [], "x.failed": []}},
        "themes/fantasy/quests/nouns.json": {"goods_by_tag": {
            t: [t] for t in ["food", "fuel", "build", "metal", "tool", "military", "cloth", "luxury"]}},
    }
    econ = {"grain": 1.0, "meat_fish": 1.0, "timber": 1.0, "stone": 0.5, "iron": 0.5, "cloth": 0.8, "luxury": 0.4}
    for i, b in enumerate(BIOMES):
        e = {g: round(w + 0.3 * i, 2) for g, w in econ.items()}
        files[f"biomes/{b}.json"] = {"id": b, "settlement": {"max_tier": "city", "economy": e}}
    files["biomes/late.json"] = {"id": "late", "settlement": {"max_tier": "city", "economy": econ}}
    return files


CONTRACT = """# Contract

## 4. Random numbers

### 4.3 Named streams

```
0x02 GEN   01 Name 02 Traits 0B AnimalTraits
0x04 ECO   01 Production 02 Price 03 Caravan 06 Trade
0x05 PPL   05 Schedule 06 CatchUp
0x0A QST   01 Detect 02 Beat 03 Twist 05 Reward 06 Moot 07 Complication 08 Callback
```

## 6. Tables

### 6.2 Person

| Field | Type | Notes |
|---|---|---|
| schedule_phase, last_local_tick | `u8, Tick` | region |

### 6.4 Settlement

| Field | Type | Notes |
|---|---|---|
| stock, demand | `fxl[G]` x2 | goods |
| price, price_smoothed | `fx[G]` x2 | prices |

### 6.11 Side tables

| **Quest** **[M4]** | `{situation, giver}` | |

### 6.13 Animal (v0.3) **[M4]**

| Field | Type | Notes |
|---|---|---|
| species | `TagId` | |
| kind | `u8` | |
| owner | `EntityId` | |
| health | `Lvl` | |
| value | `fx` | |

## 13. Configuration hooks

### 13.3 Stream to knob table

| Stream | Registry | Knobs | Default | Range |
|---|---|---|---|---|
""" + "".join(f"| {s} | `{reg}` | " + ", ".join(f"`{k}`" for k in kns) + " | 1.0 | 0-2 |\n"
             for s, (reg, kns) in STREAMS.items()) + """
## 15. Save format

### 15.2 Chunks

| `SETL` `BLDG` `SITU` `QUST` `ANML` | tables |

### 15.3 Snapshot plus deltas

Keyframes and deltas.

## 17. Godot API

`prices(settlement) -> Dictionary`, `schedule_of(person, tick) -> Dictionary`

## 20. Multiplayer

### 20.5 Delta encoders

Every chunk has one.
"""

STRUCTURES = """# Structures

### 3

`npc_recipe{in,out,per}` in the **basic 8 goods** (quantity only).

### 9.1 Businesses

Each one has an NPC recipe in the **basic 8 goods** (grain, meat_fish, timber, stone, iron, tools_weapons, cloth, luxury), and so on.

## 11. Milestone placement

- **M3** (5): `cottage`, `farmstead`
- **M4** (13, lite): `granary`, `watermill`, `smithy`, `charcoal_camp`, `sawmill`, `fishery`, `mine_head`, `bridge`, `market_cross`, `trading_post`, `tavern`, `chapel`, `grove_sanctuary`
"""

GAME_PLAN = """# Plan

## 6. Milestones

### M4: "The Living Valley" (5-6 weeks)
- Structures M4 lite: 13 types; each of the 6 biomes shows at least 2 signature types.
- Chronicle with 8 goods and local prices.
- Situations -> the first 6 quest kinds with beat templates.

### M5: Quests
"""


def write_tree(root, files=None):
    files = files if files is not None else data_tree()
    data, docs = os.path.join(root, "data"), os.path.join(root, "docs")
    for rel, obj in files.items():
        p = os.path.join(data, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w", encoding="utf-8") as f:
            json.dump(obj, f, indent=1)
    os.makedirs(docs, exist_ok=True)
    for name, text in (("SIM_CONTRACT.md", CONTRACT), ("STRUCTURES.md", STRUCTURES), ("GAME_PLAN.md", GAME_PLAN)):
        with open(os.path.join(docs, name), "w", encoding="utf-8") as f:
            f.write(text)
    return data, docs


def fresh():
    return copy.deepcopy(data_tree())


def find(types, tid):
    return next(t for t in types if t["id"] == tid)
