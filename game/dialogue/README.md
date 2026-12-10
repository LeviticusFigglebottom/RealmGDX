# game/dialogue — topic dialogue, barks and the conversation UI (M2)

Owner: the M2 "NPC minds + dialogue" workflow. It reads `data/dialogue/*.json` and
`data/themes/fantasy/dialogue/*.json` (the `realm-grammar/1` text grammar, voice, quirk hooks, deed surfacing,
attitudes, barks) and the `game/people` store. It never edits scenes or autoloads. Every script is used through
`preload`.

| file | role |
|---|---|
| `text_grammar.gd` | realiser: `#sym.mods#`, `{path\|form.mods}`, `[k:#sym#]`, `(?opt?)`, `when` predicates, voice weights (trait poles, mood, opinion, role, place, knobs, variety), lexicon forms, transforms (hedges, oaths, liar's tell, slur, address, quirk tics). `TextGrammar.shared()` keeps one per process |
| `dialogue_context.gd` | builds the grammar context from the store: `speaker`, `listener`, `rel`, `place`, `fact`, `subject`. The agent is named per viewer ("you", a name, or "a stranger with <look>") |
| `dialogue_memory.gd` | per-player [local] state: lines said, deeds already raised, last talk day; `to_dict`/`from_dict` |
| `dialogue_service.gd` | host conversations: open (greeting, at most one deed hook, the first-meeting quirk tic, a request hook), topics, attitudes, the arrest flow |
| `bark_director.gd` | ambient barks: priorities, cooldowns, hearing radius, max 2 audible; crime barks from witnessed deeds; first-sight quirk tells |
| `ui/dialogue_panel.gd` | `CanvasLayer` panel for one local player, readable in both cameras; keys 1–9, Esc/Tab, mouse |
| `ui/bark_label.gd` | `Label3D` bark over a head (billboard, fixed pixel size, outlined, one per speaker, fades) |

## Wiring (for the integrator)

```gdscript
const Svc := preload("res://dialogue/dialogue_service.gd")
var dialogue = Svc.new(store)                       # store = InnSeed.build(); registers ops learn_fact + converse
dialogue.witness_fn = func(agent, target): return CrimeWitness.witnesses(store, agent, target, act_pos, InnLayout.observers(store), los)
bus.sim_sink = func(cmd: GameCommand) -> void:      # CommandBus chain: dialogue first, then the sim
	if not dialogue.handle_command(cmd):
		store.submit(cmd.actor_id, cmd.op, cmd.args, cmd.client_seq)
dialogue.response.connect(func(pid, resp): panels[pid].show_response(resp))      # host → that player's client only
dialogue.outcome.connect(func(pid, npc, what): if what == "combat": bubble.start_fight(npc, pid))
panel.choice_selected.connect(func(npc, choice): source.send(&"dialogue_choice", {"npc": npc, "choice": choice}))
```
- **Talk key**: send `dialogue_choice {npc, choice: "open"}`. Every later pick is another `dialogue_choice`.
- **Response**: `resp` is `{npc, player, speaker, lines: [{who, text, kind}], menu: [{id, label}], closed, outcome, tick}`.
  - `kind` is one of greet, deed, tic, hook, topic, rumour, refusal, farewell, arrest.
- **Choice ids**:
  - `open`
  - `topic:<rumours|people|self|smalltalk|your_deeds|prices|work|why>`
  - `people:<person id>`
  - `attitude:<charm|bribe|threaten>`
  - `arrest:<pay|jail|resist>`
  - `farewell`
- **Ops** this layer submits:
  - `converse {npc, familiarity, opinion}`
  - `learn_fact {event, source, confidence, distortion}`
  - `pay {to, amount, reason:"fine"}`
  - Deeds: Bribe, Threaten, Yield, Gift
- **Barks**:
  - `var barks = BarkDirector.new(store)`. Each frame call `barks.update(dt, hearers, speakers)`.
    - `hearers` is `[{id, pos}]`, one entry per local or remote player in this Bubble.
    - `speakers` is `{person_id: head_pos}`.
  - On `barks.bark(speaker, text, priority, kind, duration)`, call `BarkLabel.spawn(world, head_pos, text, duration, priority, speaker)`. Show it to every hearer in range.
  - `barks.tell(speaker, cue)` is the visible quirk cue (`hum`, `count_coins`, `whittle`, …) for the presenter to animate.
  - `barks.on_deed(deed)` fires the crime barks.
- **Player look** for strangers: set `DialogueContext.player_looks[player_id] = {look_phrase, wet, soot, bloodied, glow, armed}` from the Bubble.

## Rules kept
- **No player singleton.** Sessions, memory and UI are keyed by player Person id. Two players at one NPC get separate sessions. Knowledge is per player: a deed hook only raises deeds whose agent is the listener.
- **Words never change the sim directly.** Every effect is a journaled command or Deed submitted to the store, so a replay gives the same state.
- **Line selection** draws on `dialogue.lines` (local): a seed of (npc, topic, event, player), mixed with the per-player memory penalty. Lines are presentation only, not replicated state.
- **One deed changes the next day.** Witnesses hold it at once (hops 0). Overnight it spreads (hops ≥ 1, named source). The next conversation opens with a deed line: `[when] [source] what [hedge]. reaction` (deed_surfacing.json).
- **The P4 gate.** Every notable shows a visible quirk within 30 s:
  - `BarkDirector` emits `tell` on first sight and a quirk bark within 14 s;
  - the first conversation always carries the quirk tic.

## Tests
```
godot --headless --path game --script res://dialogue/tests/test_next_day.gd     # one deed changes the next day's line
godot --headless --path game --script res://dialogue/tests/test_multiplayer.gd  # 2 players over CommandBus: isolation, forgery, determinism, deltas
godot --headless --path game --script res://dialogue/tests/test_coverage.gd     # ~1000 lines over 3 days × 2 players: no unresolved tokens
godot --path game --fixed-fps 30 --resolution 1280x720 --script res://dialogue/tests/capture_ui.gd -- <out_dir>   # panel + barks, both cameras (not headless)
```
