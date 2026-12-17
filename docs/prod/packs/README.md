# Lane c-packs: layered data packs

Branch `claude/cloud-c-packs` (from `claude/overhaul-integration` @ `3dd7b6eb`).

## State

In progress. Done: registry map, design, shared rule source, Python resolver + `tools/mod_lint` with tests and
fixtures. Next: the GDScript resolver, its headless tests, CI wiring, then registry migrations.

## Documents

- `REGISTRY_MAP.md`: how every file under `data/` is loaded today.
- `DESIGN.md`: layer order, manifest, merge semantics, security rules, API, decisions.

## Gates

Not run yet on this branch (see the final section when the lane closes).
