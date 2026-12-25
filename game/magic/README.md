# game/magic — spells on MatterSim (M2)

`MagicData` loads `data/magic/*` (spells, forms, substances/schema_mapping, budgets, costs, progression ranks).
`MagicSystem` (RefCounted) runs casts: windup -> release -> bolt flight / touch trace -> impact. An impact is only
MatterSim ops (`paint`, `add_heat`, `discharge`, `add_wetness`, `impulse`) plus body ops on a hit actor, all under
one blame slot (`region.begin_act(caster, "spell.<id>")`). There is no per-spell or per-combo code: soak+shock,
burning doors and spreading fire come out of the sim rules.

## API
- `execute(cmd: GameCommand) -> String` — the bus executor for op `cast` (args: `spell`, optional `dir`, `target`, `point`, `origin`). Returns "" or a refusal reason.
- `cast(actor_id, args)`, `tick(dt)`, `will_of(actor)`, `apply_knobs(cfg)` (`magic.*` config knobs).
- Hooks: `legality` (actor, spell) -> bool forbidden (IllegalCasting deed), `locator` (actor) -> {pos, dir}, `ranks`.
- Signals: `cast_started, cast_released, cast_refused, bolt_moved, impact, impulse_requested, tell, backlash`.
- Will: pool 74, regen 1.5 %/s after 3 s, 50 % debt allowed, backlash beyond it.
- Harmful classes against a person emit Assault; consequences (Wound, Kill, Arson, Vandalism, BuildingDamaged) come from `game/matter`.

## Wiring
`magic.data = MagicData.new().load_all(); magic.region/actors/deeds = ...`; register `magic.execute` for op `cast` on the CommandBus; `MatterView.watch_magic(magic)` for visuals.

## Tests
- `tests/test_soak_shock.gd` — Tide soaks two villagers, Storm shocks one, the other is hurt via conduction (11/11).
- `tests/test_door_burn.gd` — ember_dart at the cottage door: route opens, haystack and bystander burn, NPCs fetch water / flee, Arson/Vandalism/Wound/Extinguish deeds (13/13).
