# Coding Standards — The Last Abbasid

Distilled from the canonical GDD (§0.1, §23). The GDD ([docs/GDD.md](GDD.md)) wins on any conflict.

## Language

- **Typed GDScript only**: typed variables, parameters, and return values.
- `class_name` for reusable project types (Resources, components, state bases). Autoload scripts do **not** declare `class_name`.
- `StringName` (`&"name"`) for frequently compared IDs: input actions, groups, state names.
- Follow the official GDScript style guide: `snake_case` files/functions/variables, `PascalCase` classes/nodes, `SCREAMING_SNAKE_CASE` constants. Tabs for indentation.

## Architecture rules

- Composition over deep inheritance. Scenes are reusable entities; scripts are behavior; **Resources hold tuning data**; signals communicate events.
- Signals up, calls down: a node calls into its children, and emits signals for its owners.
- No giant manager or player scripts. A script beyond ~300–500 lines is a review signal.
- Components must not assume unrelated siblings exist — dependencies are exported or injected explicitly.
- Autoloads are reserved for truly global services (`GameSession`, `SceneRouter`, later `SaveManager`). No universal EventBus.
- Every gameplay value is editable via `@export` or a Resource — never hard-coded in multiple scripts.
- Every feature must be testable in a small dedicated scene under `scenes/levels/test_levels/` or `tests/`.

## Error handling

- `assert()` for developer-only invariants.
- `push_warning()` for recoverable setup problems (missing optional presentation assets).
- `push_error()` for missing required dependencies.
- **Never silently ignore a missing combat data Resource.**

## Performance habits

- Cache child references with `@onready`; no per-frame `get_node()` or group lookups in physics loops.
- Profile before optimizing; no premature pooling or threading.

## Version control

- Small, coherent commits. `.godot/` is never committed; `*.import` metadata **is** committed.
- Each milestone gets a playable tagged build (`m0-bootstrap`, `m1-movement`, ...).

## Scope discipline

- Items in GDD §2.2 (non-goals) are not implemented in Chapter One — no exceptions without Shehab explicitly reopening scope.
- New-system requests get classified first: Chapter One requirement / polish / future roadmap / rejected (GDD §0.2). Default to the smallest solution.
