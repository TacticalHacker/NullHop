# Implementation Plan: Player Movement and Obstacles

**Branch**: `001-player-movement-obstacles` | **Date**: 2026-12-16 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-player-movement-obstacles/spec.md`

## Summary

Build a fixed-speed player who can run, jump, double jump and duck, and a test course of spikes, gaps and overhead hazards that restarts on failure. All rules (movement, jump reach, course validity, attempt outcome) live in plain GDScript classes covered by GdUnit4 tests. Scenes are thin adapters. The course is data, and a validator proves it is passable and ramps up in difficulty. See [research.md](research.md) for decisions.

## Technical Context

**Language/Version**: GDScript, Godot 4.8 (standard build), statically typed

**Primary Dependencies**: None at runtime. GdUnit4 v6.x for tests (addon, dev only); Godot 4.8 compatibility unverified (risk R1)

**Storage**: N/A (no saves in v1)

**Testing**: GdUnit4 unit tests under `tests/rules/`; manual checks and playtest per [quickstart.md](quickstart.md)

**Target Platform**: Android (landscape) via GL Compatibility; desktop keyboard for development

**Project Type**: Mobile game (single Godot project, repository root)

**Performance Goals**: 60 fps on a mid-range phone; restart in under 1 s (SC-008)

**Constraints**: Rules free of scene-tree dependencies; one set of input actions for keyboard and touch; CC0 assets only (none needed here, placeholder shapes)

**Scale/Scope**: One course of about 130 tiles (about 2,300 px), one character, 3 obstacle kinds

## Constitution Check

*GATE: passed before Phase 0 and re-checked after Phase 1 design.*

| Principle | Status | Evidence |
| --------- | ------ | -------- |
| I. Rules in plain scripts | Pass | `PlayerMotion`, `JumpReach`, `CourseLayout`, `CourseValidator`, `AttemptRules` in `scripts/rules/`, no scene-tree use |
| II. One scene per thing | Pass | Separate player, hazard, end zone and course scenes |
| III. Signals over coupling | Pass | Two bus signals, [contracts/events.md](contracts/events.md); no node-path reaching |
| IV. Test the rules | Pass | One GdUnit4 suite per rule class (see tasks); rules are written test-first |
| V. Red CI blocks the merge | N/A now | CI is roadmap milestone 9; tests must pass locally until then |
| VI. No secrets in Git | Pass | No keys or credentials involved |
| VII. Small and shippable | Pass | Ducking and overhead hazards were added by constitution v1.1.0; no other scope added |

No violations, so the Complexity Tracking table is not needed.

## Project Structure

### Documentation (this feature)

```text
specs/001-player-movement-obstacles/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── input-actions.md
│   └── events.md
├── checklists/
│   └── requirements.md
└── tasks.md
```

### Source Code (repository root)

```text
project.godot                          autoloads + main scene added
scripts/
├── rules/                             pure, tested
│   ├── movement_settings.gd           tunable numbers (Resource)
│   ├── player_motion.gd               jump / double jump / duck / speed rules
│   ├── jump_reach.gd                  how far and high a jump goes
│   ├── course_layout.gd               segment data + the default course
│   ├── course_validator.gd            passability and difficulty ramp checks
│   └── attempt_rules.gd               running / failed / completed
├── autoload/
│   ├── input_actions.gd               registers the four actions
│   └── event_bus.gd                   two signals
└── entities/                          thin scene scripts
    ├── player.gd
    ├── hazard.gd
    ├── end_zone.gd
    └── course.gd
scenes/
├── player/player.tscn
├── hazards/hazard.tscn                spike and overhead share one scene
├── levels/test_room.tscn              empty room for the US1 independent test
├── levels/end_zone.tscn
└── levels/test_course.tscn            main scene
tests/rules/
├── test_player_motion.gd
├── test_jump_reach.gd
├── test_course_validator.gd
└── test_attempt_rules.gd
```

**Structure Decision**: Single Godot project at the repository root, following the layout fixed in the README and constitution. A new `scenes/hazards/` folder is added because the hazard scene is shared by two obstacle kinds. Hazard art is placeholder rectangles, so no files are needed under `assets/`.
