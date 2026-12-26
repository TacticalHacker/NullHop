# Null Hop

Small original 2D platformer for Android and the web (iPhone web app), built in Godot 4.8 (GDScript, GL Compatibility).
Published under Tactical Hacker. Read `.specify/memory/constitution.md` before changing anything;
it is the source of truth for architecture and scope.

## Layout

The Godot project root is the repo root (`project.godot`).

- `scenes/` one scene per thing: `player`, `enemy`, `coin`, `levels`, `ui`
- `scripts/rules/` pure game rules, no scene-tree dependencies, fully unit-tested
- `scripts/entities/`, `scripts/ui/` thin scene scripts that call into the rules
- `scripts/autoload/` singletons (keep minimal, e.g. an event bus)
- `assets/` sprites, audio, fonts (CC0 / permissive only, note the source)
- `tests/` GdUnit4 tests
- `tools/` asset generators (`make_player_sprite.py`, `make_scenery_art.py`, `make_world_art.py`, `make_icon.py`) `build_android.sh`, which builds the signed APK into `build/`, and `build_web.sh`, which builds the web version into `build/web/`
- `web/` page shell for the web export (`shell.html`, used by the "Web" preset)
- `specs/`, `docs/` Spec Kit output and docs (hidden from Godot by `.gdignore`)
- `.specify/`, `.claude/skills/` Spec Kit setup

## Conventions

- GDScript with static typing (`var x: int`, typed function signatures).
- Tabs for indentation. `snake_case` files, variables and functions; `PascalCase` classes and nodes.
- Communicate with signals; do not reach into other scenes by node path.
- Add or update a GdUnit4 test for every rule change.
- Never hand-write `.uid` files or scene UIDs; let the Godot editor generate them.
- Never commit keystores, passwords or `.env` files. The release key lives in `~/.nullhop-signing/`, outside the repo.

## Workflow

Use the Spec Kit skills: `/speckit-constitution`, `/speckit-specify`, `/speckit-clarify`,
`/speckit-plan`, `/speckit-tasks`, `/speckit-analyze`, `/speckit-implement`.
Do not commit or push unless asked.
