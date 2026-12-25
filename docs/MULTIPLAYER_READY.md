# Multiplayer-ready architecture (binding from M1 onward)

Owner decision (GAME_PLAN §8 row 10): multiplayer ships later, but every system is built so that adding it is a seamless integration, not a rewrite.
The target model is **server-authoritative co-op/shared world**. One host runs Chronicle and the Bubble simulation, and clients present it. A dedicated server is the same binary running headless.

## Rules
1. **No player singleton.** Players are `Person` entities with a `PlayerSlot` component (0..N-1). Code never assumes `player_count == 1`. GDScript gets players via `World.players()`; no global `Player` autoload holds game state.
2. **Every player action is a command.** Input → `Command{actor_id, kind, args, client_seq}` → the same two-phase apply path the simulation already uses (SIM_CONTRACT two-phase tick). Presentation never mutates sim state directly. This includes crafting, dialogue choices, digging and building edits, trades and spells.
3. **Authoritative state is separate from presentation.**
   - Sim and world state live in C++ (Chronicle, VoxelWorld edit logs, MatterSim). Nodes, animation, VFX and audio are views of it.
   - Local prediction is allowed only for the player's own movement and swing feel, and it must be reconcilable.
4. **Deterministic core.** Chronicle is already bit-deterministic.
   - VoxelWorld edits are logged per brick (save deltas = network deltas).
   - MatterSim runs only on the authority; clients get its state as deltas.
5. **Interest management via tiers.** A Bubble is per player; overlapping bubbles merge. Streaming, AI LOD and MatterSim focus already take a focus point; they must accept a *set* of focus points.
6. **Serialisation everywhere.** Every component that can change at runtime has a versioned binary delta encoder. Saves use the same encoders. Snapshot + delta replay must reproduce state hashes, and the existing golden-hash tests enforce this.
7. **IDs are global and stable.** Use the 64-bit entity ids from SIM_CONTRACT. Godot node paths or instance ids are never used as identity across save or network boundaries.
8. **Time.**
   - The sim clock is authoritative.
   - Sleep and wait "compression" is a world-level request, and needs agreement once there are 2+ players. Single-player auto-agrees.
   - Pause is a host setting.
9. **Per-player UI state** (journal, map knowledge, known recipes, reputation views) is keyed by player id, not global.
10. **Config.** World config is host-owned; client prefs (camera, `combat.style`, accessibility) are per-player.

## Verification
Every milestone verifier runs:
- a 2-player headless test (two `PlayerSlot`s driven by scripted commands) on whatever systems exist, checking that it does not crash, the state hash is deterministic, and the players' actions don't interfere;
- a grep lint for player-singleton patterns.
